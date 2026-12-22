import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:audio_session/audio_session.dart' as audioSession;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/services/app_resync.dart';
import 'package:studiopass/core/services/shared_prefs.dart';
import 'package:studiopass/core/services/socket_service.dart';
import 'package:studiopass/core/widgets/custom_progress_dialog.dart';
import 'package:studiopass/features/chat/controllers/chat_controller.dart';
import 'package:studiopass/features/chat/services/voice_playback_manager.dart';
import 'call_history_controller.dart';

enum CallState {
  idle,
  requesting,
  queued,
  connecting,
  active,
}

class CallController extends GetxController with WidgetsBindingObserver {
  static CallController get to => Get.find();

  // ─── State ───────────────────────────────────────────────────────────────
  final state = CallState.idle.obs;
  final callId = ''.obs;
  final channelName = ''.obs;
  final token = ''.obs;
  final uid = 0.obs;
  final stationId = ''.obs;
  final stationName = ''.obs;
  final stationLogo = ''.obs;
  final isStationActive = false.obs;
  final showName = ''.obs;
  final operatorName = ''.obs;
  final duration = 0.obs;
  final isMuted = false.obs;
  final isSpeakerOn = true.obs;
  final errorMessage = ''.obs;
  final isMinimized = false.obs;

  /// Agora lost the connection and is trying to get it back (the call screen shows "Reconnecting…")
  final isReconnecting = false.obs;

  // ─── Agora ───────────────────────────────────────────────────────────────
  RtcEngine? _engine;
  RtcEngineEventHandler? _eventHandler;
  Timer? _durationTimer;

  // ─── Waiting Audio Player ────────────────────────────────────────────────
  AudioPlayer? _waitingAudioPlayer;
  Timer? _waitingAudioRepeatTimer;
  StreamSubscription? _audioPlayerCompleteSub;

  // ─── Re-entrancy guard ──────────────────────────────────────────────────
  bool _isCleaningUp = false;
  bool _isEndingCall = false;

  /// Set when the user cancels while the call request is still in flight
  bool _cancelRequested = false;
  Future<void>? _engineCleanupFuture;

  /// The server-side end/cancel of the call that was just closed on screen. A new call request waits for it,
  /// otherwise the server still sees the old call and answers "You already have an active call".
  Future<void>? _pendingEndFuture;

  /// While queued: asks the server every 15 s whether the call was answered or ended (socket events can be missed)
  Timer? _queuePollTimer;

  /// Agora has been reconnecting for too long -> give up
  Timer? _reconnectTimer;

  /// The operator's connection dropped (not a deliberate hang-up): wait briefly for them to come back
  Timer? _remoteDropTimer;

  StreamSubscription? _resyncSub;
  bool _isResyncing = false;

  static const Duration _reconnectGiveUp = Duration(seconds: 30);
  static const Duration _remoteDropGrace = Duration(seconds: 12);

  bool _noAnswer(Object e) =>
      e is TimeoutException || e is SocketException || e is http.ClientException;

  // ─── Lifecycle ───────────────────────────────────────────────────────────
  bool _wasInCallBeforeBg = false;

  // ─── Agora App ID ────────────────────────────────────────────────────────
  String get _agoraAppId => dotenv.get('AGORA_APP_ID', fallback: '');

  // ─── Listeners ───────────────────────────────────────────────────────────
  StreamSubscription? _callAcceptedSub;
  StreamSubscription? _callEndedSub;
  StreamSubscription? _callRemovedSub;
  StreamSubscription? _callCancelledSub;

  // ─── iOS Audio Session Interruption Listener ─────────────────────────────
  StreamSubscription? _audioInterruptionSub;

  // ─── iOS Audio Session Configuration ─────────────────────────────────────
  /// Configure AVAudioSession for iOS active calls.
  /// Must be called before Agora joins channel so mic + speaker route correctly.
  Future<void> _configureAudioSessionForCall() async {
    if (!Platform.isIOS) return;
    try {
      final session = await audioSession.AudioSession.instance;
      await session.configure(audioSession.AudioSessionConfiguration(
        avAudioSessionCategory: audioSession.AVAudioSessionCategory.playAndRecord,
        avAudioSessionCategoryOptions: audioSession.AVAudioSessionCategoryOptions.defaultToSpeaker,
        avAudioSessionMode: audioSession.AVAudioSessionMode.defaultMode,
        androidAudioAttributes: const audioSession.AndroidAudioAttributes(
          contentType: audioSession.AndroidAudioContentType.speech,
          flags: audioSession.AndroidAudioFlags.none,
          usage: audioSession.AndroidAudioUsage.voiceCommunication,
        ),
        androidAudioFocusGainType: audioSession.AndroidAudioFocusGainType.gain,
      ));
      // Activate the session so iOS grants mic access and routes audio
      await session.setActive(true);
      debugPrint('[Call] iOS audio session configured for playAndRecord + speaker');
    } catch (e) {
      debugPrint('[Call] iOS audio session config warning: $e');
    }
  }

  /// Deactivate audio session when call ends (iOS cleanup)
  Future<void> _deactivateAudioSession() async {
    if (!Platform.isIOS) return;
    try {
      final session = await audioSession.AudioSession.instance;
      await session.setActive(false);
      debugPrint('[Call] iOS audio session deactivated');
    } catch (e) {
      debugPrint('[Call] iOS audio session deactivate warning: $e');
    }
  }

  /// Listen for audio session interruptions on iOS (incoming phone call, Siri, alarm)
  void _startAudioInterruptionListener() {
    if (!Platform.isIOS) return;
    _audioInterruptionSub?.cancel();
    () async {
      try {
        final session = await audioSession.AudioSession.instance;
        _audioInterruptionSub = session.interruptionEventStream.listen((event) {
          if (event.begin) {
            debugPrint('[Call] iOS audio interruption BEGAN (${event.type}) — call audio may pause');
            // Mute mic during interruption to prevent echo/feedback
            if (_engine != null && !isMuted.value) {
              _engine!.muteLocalAudioStream(true);
            }
          } else {
            debugPrint('[Call] iOS audio interruption ENDED — restoring call audio');
            // Restore the mic to what the user chose (a muted caller stays muted)
            if (_engine != null) {
              _engine!.muteLocalAudioStream(isMuted.value);
            }
            // Re-apply speaker/earpiece routing
            if (_engine != null) {
              try {
                _engine!.setDefaultAudioRouteToSpeakerphone(isSpeakerOn.value);
                _engine!.setEnableSpeakerphone(isSpeakerOn.value);
              } catch (_) {}
            }
          }
        });
      } catch (e) {
        debugPrint('[Call] iOS audio interruption listener warning: $e');
      }
    }();
  }

  /// Stop audio interruption listener
  void _stopAudioInterruptionListener() {
    _audioInterruptionSub?.cancel();
    _audioInterruptionSub = null;
  }

  // ─── Apply Speaker / Earpiece to Waiting Audio ────────────────────────────
  /// The waiting prompt plays as CALL audio (voice communication), like the call itself. As media audio Android
  /// always used the loudspeaker, whatever the Speaker button said.
  AudioContext _waitingAudioContext() {
    return AudioContext(
      android: AudioContextAndroid(
        isSpeakerphoneOn: isSpeakerOn.value,
        stayAwake: false,
        contentType: AndroidContentType.speech,
        usageType: AndroidUsageType.voiceCommunication,
        audioFocus: AndroidAudioFocus.gain,
        audioMode: AndroidAudioMode.inCommunication,
      ),
      iOS: AudioContextIOS(
        category: AVAudioSessionCategory.playAndRecord,
        options: isSpeakerOn.value ? {AVAudioSessionOptions.defaultToSpeaker} : {},
      ),
    );
  }

  /// Speaker button while waiting: move the prompt and carry on from the same point (a new context re-prepares it).
  Future<void> _applySpeakerToWaitingAudio() async {
    final player = _waitingAudioPlayer;
    if (player == null) return;
    try {
      final position = await player.getCurrentPosition();
      await player.setAudioContext(_waitingAudioContext());
      if (position != null && position > Duration.zero) {
        await player.seek(position);
      }
    } catch (e) {
      debugPrint('[Call] Error updating waiting audio route: $e');
    }
  }

  /// Back to normal media audio after a call, so voice notes and other sounds are not left in call mode.
  Future<void> _restoreNormalAudio() async {
    try {
      await AudioPlayer.global.setAudioContext(AudioContextConfig().build());
    } catch (e) {
      debugPrint('[Call] Could not restore normal audio mode: $e');
    }
  }

  // ─── Waiting Audio Control ───────────────────────────────────────────────
  Future<void> _startWaitingAudio() async {
    try {
      await _stopWaitingAudio();
      _waitingAudioPlayer = AudioPlayer();
      await _waitingAudioPlayer!.setReleaseMode(ReleaseMode.stop);
      await _waitingAudioPlayer!.setAudioContext(_waitingAudioContext());
      await _waitingAudioPlayer!.setVolume(1.0);

      _audioPlayerCompleteSub = _waitingAudioPlayer!.onPlayerComplete.listen((_) {
        debugPrint('[Call] Waiting audio prompt finished. Pausing 3.5s before repeating...');
        _waitingAudioRepeatTimer?.cancel();
        if (state.value == CallState.queued || state.value == CallState.requesting) {
          _waitingAudioRepeatTimer = Timer(const Duration(milliseconds: 3500), () async {
            if (state.value == CallState.queued || state.value == CallState.requesting) {
              try {
                await _waitingAudioPlayer?.play(AssetSource('audio/call_waiting.mp3'));
              } catch (e) {
                debugPrint('[Call] Error replaying waiting audio: $e');
              }
            }
          });
        }
      });

      await _waitingAudioPlayer!.play(AssetSource('audio/call_waiting.mp3'));
      debugPrint('[Call] Started playing waiting queue audio prompt');
    } catch (e) {
      debugPrint('[Call] Failed to play waiting audio: $e');
    }
  }

  Future<void> _stopWaitingAudio() async {
    try {
      _waitingAudioRepeatTimer?.cancel();
      _waitingAudioRepeatTimer = null;
      _audioPlayerCompleteSub?.cancel();
      _audioPlayerCompleteSub = null;
      if (_waitingAudioPlayer != null) {
        await _waitingAudioPlayer!.stop();
        await _waitingAudioPlayer!.dispose();
        _waitingAudioPlayer = null;
        debugPrint('[Call] Stopped waiting queue audio');
      }
    } catch (e) {
      debugPrint('[Call] Error stopping waiting audio: $e');
    }
  }

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _listenSocketEvents();

    // Network/socket came back or the app returned: re-check a waiting call, finish an unsent "end"
    _resyncSub = AppResync.stream.listen((_) {
      _resyncCallState();
      _finishPendingEnd();
    });
    _finishPendingEnd();
  }

  @override
  void onClose() {
    _resyncSub?.cancel();
    _queuePollTimer?.cancel();
    _reconnectTimer?.cancel();
    _remoteDropTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _callAcceptedSub?.cancel();
    _callEndedSub?.cancel();
    _callRemovedSub?.cancel();
    _callCancelledSub?.cancel();
    _audioInterruptionSub?.cancel();
    _endCallCleanup(isDisposing: true);
    super.onClose();
  }

  // ─── App Lifecycle ──────────────────────────────────────────────────────

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
        _wasInCallBeforeBg = this.state.value == CallState.active ||
            this.state.value == CallState.connecting;
        debugPrint('[Call] App backgrounded (wasInCall: $_wasInCallBeforeBg)');
        break;
      case AppLifecycleState.resumed:
        debugPrint('[Call] App resumed (wasInCall: $_wasInCallBeforeBg)');
        if (!SocketService.isConnected) {
          SocketService.connect();
        }
        if (_wasInCallBeforeBg) {
          _verifyCallSurvival();
        }
        _wasInCallBeforeBg = false;
        _resyncCallState();
        break;
      case AppLifecycleState.detached:
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        break;
    }
  }

  // ─── Socket Listeners ────────────────────────────────────────────────────

  void _listenSocketEvents() {
    _callAcceptedSub?.cancel();
    _callEndedSub?.cancel();
    _callRemovedSub?.cancel();
    _callCancelledSub?.cancel();

    _callAcceptedSub = SocketService.onCallAccepted.listen((data) async {
      final incomingCallId = data['callId'] as String?;
      if (incomingCallId != null &&
          incomingCallId == callId.value &&
          (state.value == CallState.queued || state.value == CallState.requesting)) {
        await VoicePlaybackManager.instance.stopAll();
        _stopQueuePoll();
        await _stopWaitingAudio();
        final chName = data['channelName'] as String? ?? '';
        final opName = data['operatorName'] as String? ?? 'Operator';

        channelName.value = chName;
        operatorName.value = opName;
        state.value = CallState.connecting;

        _joinCallAndGetToken();
      }
    });

    _callEndedSub = SocketService.onCallEnded.listen((data) {
      final endedCallId = data['callId'] as String?;
      if (endedCallId != null && endedCallId == callId.value && state.value != CallState.idle) {
        final reason = data['reason'] as String? ?? '';
        final msg = data['message'] as String? ?? '';
        _endCallCleanup();
        if (reason == 'timeout') {
          Get.snackbar('Call', msg.isNotEmpty ? msg : 'The station was unable to take your call. Please try again later.');
        } else if (reason == 'join_timeout') {
          Get.snackbar('Call', msg.isNotEmpty ? msg : 'Connection could not be established.');
        } else if (reason == 'operator_disconnected') {
          Get.snackbar('Call', msg.isNotEmpty ? msg : 'Operator disconnected.');
        } else if (reason == 'show_ended') {
          Get.snackbar('Call', msg.isNotEmpty ? msg : 'The show has ended.');
        } else if (reason == 'user_disconnected') {
          // User disconnected — we're the operator side, just clean up
        } else {
          Get.snackbar('Call', msg.isNotEmpty ? msg : 'Call ended.');
        }
      }
    });

    // Note: onCallRemoved is a station waiting-queue broadcast event.
    // Call terminations are handled specifically by onCallEnded and onCallCancelled.

    _callCancelledSub = SocketService.onCallCancelled.listen((data) {
      final cancelledCallId = data['callId'] as String?;
      if (cancelledCallId != null &&
          cancelledCallId == callId.value &&
          (state.value == CallState.queued || state.value == CallState.connecting)) {
        _endCallCleanup();
        Get.snackbar('Call', 'Call cancelled. Studio Credit refunded.');
      }
    });
  }

  // ─── Request Call ────────────────────────────────────────────────────────

  Future<bool> requestCall({
    required String stationId,
    required String stationDisplayName,
    required String activeShowName,
    String? stationLogoUrl,
    bool isActive = false,
    VoidCallback? onRetry,
  }) async {
    if (state.value != CallState.idle) return false;

    // The previous call was closed on screen but the server may not know yet: let that finish first
    final pending = _pendingEndFuture;
    if (pending != null) {
      try {
        await pending.timeout(const Duration(seconds: 8));
      } catch (_) {}
    }

    // Upfront Microphone Permission Check
    final micStatus = await Permission.microphone.request();
    if (!micStatus.isGranted) {
      debugPrint('[Call] Microphone permission denied upfront');
      if (micStatus.isPermanentlyDenied) {
        _showMicrophoneSettingsDialog();
      } else {
        Get.snackbar('Microphone Required', 'Microphone permission is required to make voice calls.');
      }
      return false;
    }

    _cancelRequested = false;
    state.value = CallState.requesting;
    this.stationId.value = stationId;
    stationName.value = stationDisplayName;
    stationLogo.value = stationLogoUrl ?? '';
    isStationActive.value = isActive;
    showName.value = activeShowName;
    errorMessage.value = '';

    try {
      final response = await ApiService.post(
        ApiEndpoints.callRequest,
        {'stationId': stationId},
      ).timeout(const Duration(seconds: 20));
      final result = ApiService.handleResponse(response);

      if (result['success'] == true) {
        final data = result['data'];

        // The user cancelled while the request was still in flight: cancel the new call right away
        if (_cancelRequested) {
          _cancelRequested = false;
          final createdCallId = (data['callId'] ?? '').toString();
          if (createdCallId.isNotEmpty) {
            await _cancelOnServer(createdCallId);
          }
          _refreshCreditBalance();
          return false;
        }

        callId.value = data['callId'] ?? '';
        channelName.value = data['channelName'] ?? '';
        state.value = CallState.queued;
        _startWaitingAudio();
        _startQueuePoll();

        final remaining = data['remainingBalance'];
        if (remaining != null) {
          try {
            final chatController = Get.find<ChatController>();
            chatController.remainingMessages.value = remaining;
          } catch (_) {}
        }
        return true;
      } else {
        state.value = CallState.idle;
        errorMessage.value = result['message'] ?? 'Failed to request call';
        CustomProgressDialog.hide();
        Get.snackbar('Call', errorMessage.value);
        return false;
      }
    } catch (e) {
      // No answer at all: the server may have created the call anyway (and charged for it).
      // Ask it instead of guessing; adopt that call, or cancel it when the user already gave up.
      if (_noAnswer(e) && await _recoverRequestedCall(stationId)) {
        return true;
      }
      state.value = CallState.idle;
      CustomProgressDialog.hide();
      final errorMsg = e.toString();
      if (errorMsg.contains('Insufficient credits')) {
        errorMessage.value = 'You don\'t have enough Studio Credits to make a call.';
        if (Get.isRegistered<ChatController>()) {
          Get.find<ChatController>().showQuotaModal();
        } else {
          Get.snackbar('Call', errorMessage.value);
        }
      } else if (errorMsg.contains('No active show')) {
        errorMessage.value = 'No active show right now. Try again during show hours.';
        Get.snackbar('Call', errorMessage.value);
      } else if (errorMsg.contains('No operators online')) {
        errorMessage.value = 'No operators online. Please try again later.';
        showOperatorUnavailableModal(onRetry: onRetry);
      } else if (errorMsg.contains('already have an active call')) {
        errorMessage.value = 'You already have an active call.';
        Get.snackbar('Call', errorMessage.value);
      } else {
        errorMessage.value = 'Failed to request call. Please try again.';
        Get.snackbar('Call', errorMessage.value);
      }
      return false;
    }
  }

  void showOperatorUnavailableModal({VoidCallback? onRetry}) {
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1D2E),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.1),
              width: 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFB800).withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.headset_mic_rounded,
                  color: Color(0xFFFFB800),
                  size: 30,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Presenter Away',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Our studio presenter or operator is currently away from the console or getting ready for the next show segment.\n\nPlease hold on and try calling again in a moment!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Get.back(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00B4F5),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Got it',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  if (onRetry != null) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Get.back();
                          onRetry();
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Try Again',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: true,
    );
  }

  // ─── Get Token + Join Agora ─────────────────────────────────────────────

  /// Asks the server for the Agora token. The operator already accepted, and the server ends the call
  /// if we have not joined within its join window (45 s), so a slow network gets several tries inside
  /// that window (3 x 12 s + pauses) instead of ending the call on the first timeout.
  Future<dynamic> _fetchJoinToken() async {
    const pauses = [Duration(seconds: 1), Duration(seconds: 2)];
    for (var attempt = 0;; attempt++) {
      try {
        final response = await ApiService.post(
          ApiEndpoints.callJoin,
          {'callId': callId.value},
        ).timeout(const Duration(seconds: 12));
        return ApiService.handleResponse(response);
      } catch (e) {
        // An answer (even an error such as "call ended") is final. Only silence is retried.
        if (!_noAnswer(e) || attempt >= pauses.length) rethrow;
        if (state.value != CallState.connecting) rethrow;
        debugPrint('[Call] /call/join got no answer, retrying (${attempt + 1})');
        await Future.delayed(pauses[attempt]);
        if (state.value != CallState.connecting) rethrow;
      }
    }
  }

  Future<void> _joinCallAndGetToken() async {
    try {
      final result = await _fetchJoinToken();

      if (result['success'] == true) {
        final data = result['data'];
        final tok = data['token'] as String? ?? '';
        final userUid = data['userUid'] as int? ?? 0;
        final chName = data['channelName'] as String? ?? channelName.value;

        // Request microphone permission before joining
        final micStatus = await Permission.microphone.request();
        if (!micStatus.isGranted) {
          debugPrint('[Call] Microphone permission denied');
          _endCallAndNotifyServer();
          Get.snackbar('Call', 'Microphone permission is required for voice calls.');
          return;
        }

        token.value = tok;
        uid.value = userUid;
        channelName.value = chName;

        await _joinAgoraChannel(chName, tok, userUid);
      } else {
        _endCallAndNotifyServer();
        Get.snackbar('Call', result['message'] ?? 'Failed to connect.');
      }
    } catch (e) {
      debugPrint('[Call] Failed to get token: $e');
      _endCallAndNotifyServer();
      final errorStr = e.toString().replaceFirst('Exception: ', '');
      Get.snackbar('Call', errorStr.isNotEmpty ? errorStr : 'Failed to connect. Please try again.');
    }
  }

  Future<void> _renewAgoraToken() async {
    if (callId.value.isEmpty || _engine == null) return;
    try {
      final response = await ApiService.post(
        ApiEndpoints.callJoin,
        {'callId': callId.value},
      ).timeout(const Duration(seconds: 10));
      final result = ApiService.handleResponse(response);

      if (result['success'] == true) {
        final newToken = result['data']['token'] as String? ?? '';
        if (newToken.isNotEmpty) {
          token.value = newToken;
          await _engine?.renewToken(newToken);
          debugPrint('[Agora] Successfully renewed RTC token');
        }
      }
    } catch (e) {
      debugPrint('[Agora] Failed to renew RTC token: $e');
    }
  }

  // ─── Join Agora Channel ──────────────────────────────────────────────────

  Future<void> _joinAgoraChannel(String channel, String tok, int userUid) async {
    try {
      if (_engineCleanupFuture != null) {
        await _engineCleanupFuture;
        _engineCleanupFuture = null;
      }

      if (_engine != null) {
        try {
          if (_eventHandler != null) {
            _engine!.unregisterEventHandler(_eventHandler!);
          }
          await _engine!.leaveChannel();
          await _engine!.release();
        } catch (oldErr) {
          debugPrint('[Agora] Pre-join cleanup warning: $oldErr');
        }
        _engine = null;
      }

      // Configure iOS audio session BEFORE creating Agora engine
      await _configureAudioSessionForCall();

      _engine = createAgoraRtcEngine();
      await _engine!.initialize(RtcEngineContext(
        appId: _agoraAppId,
        channelProfile: ChannelProfileType.channelProfileCommunication,
        audioScenario: AudioScenarioType.audioScenarioDefault,
      ));

      // Start listening for iOS audio interruptions (phone call, Siri, alarm)
      _startAudioInterruptionListener();

      _eventHandler = RtcEngineEventHandler(
        onJoinChannelSuccess: (connection, elapsed) {
          debugPrint('[Agora] Joined channel: ${connection.channelId}');
          state.value = CallState.active;
          _startDurationTimer();
          try {
            _engine?.setEnableSpeakerphone(isSpeakerOn.value);
          } catch (e) {
            debugPrint('[Agora] Non-fatal setEnableSpeakerphone error: $e');
          }
        },
        onUserJoined: (connection, remoteUid, elapsed) {
          debugPrint('[Agora] Remote user joined: $remoteUid');
          // The operator came back within the grace period: the call goes on
          _remoteDropTimer?.cancel();
          _remoteDropTimer = null;
        },
        onUserOffline: (connection, remoteUid, reason) {
          debugPrint('[Agora] Remote user offline: $remoteUid, reason: $reason');
          if (reason == UserOfflineReasonType.userOfflineQuit) {
            _endCallAndNotifyServer();
            Get.snackbar('Call', 'Operator ended the call.');
            return;
          }
          // Dropped (their network blipped): give them a moment to rejoin before ending the call
          _remoteDropTimer?.cancel();
          _remoteDropTimer = Timer(_remoteDropGrace, () {
            if (state.value == CallState.active) {
              _endCallAndNotifyServer();
              Get.snackbar('Call', 'Call ended.');
            }
          });
        },
        onConnectionStateChanged: (connection, connState, reason) {
          debugPrint('[Agora] Connection state: $connState ($reason)');
          if (connState == ConnectionStateType.connectionStateReconnecting) {
            isReconnecting.value = true;
            _reconnectTimer?.cancel();
            _reconnectTimer = Timer(_reconnectGiveUp, () {
              if (isReconnecting.value && state.value != CallState.idle) {
                _endCallAndNotifyServer();
                Get.snackbar('Call', 'Connection lost. The call was ended.');
              }
            });
          } else if (connState == ConnectionStateType.connectionStateConnected) {
            isReconnecting.value = false;
            _reconnectTimer?.cancel();
            _reconnectTimer = null;
          } else if (connState == ConnectionStateType.connectionStateFailed) {
            _endCallAndNotifyServer();
            Get.snackbar('Call', 'Connection lost. The call was ended.');
          }
        },
        onTokenPrivilegeWillExpire: (connection, token) async {
          debugPrint('[Agora] Token privilege will expire soon. Renewing token...');
          await _renewAgoraToken();
        },
        onError: (errType, msg) {
          debugPrint('[Agora] Error: $errType, $msg');
          final fatalTypes = {
            ErrorCodeType.errInvalidToken,
            ErrorCodeType.errInvalidAppId,
            ErrorCodeType.errTokenExpired,
            ErrorCodeType.errInvalidArgument,
            ErrorCodeType.errNotReady,
          };
          if (fatalTypes.contains(errType)) {
            _endCallAndNotifyServer();
            Get.snackbar('Call', 'Connection error ($errType). Please try again.');
          } else {
            debugPrint('[Agora] Transient error, keeping call alive: $errType');
          }
        },
      );
      _engine!.registerEventHandler(_eventHandler!);

      await _engine!.enableAudio();
      await _engine!.enableLocalAudio(true);
      // Muted while waiting: the caller joins muted
      if (isMuted.value) {
        await _engine!.muteLocalAudioStream(true);
      }

      // Default audio route to speakerphone (loudspeaker) instead of earpiece receiver
      try {
        await _engine!.setDefaultAudioRouteToSpeakerphone(true);
        await _engine!.setEnableSpeakerphone(isSpeakerOn.value);
      } catch (spkErr) {
        debugPrint('[Agora] Non-fatal audio route warning: $spkErr');
      }

      await _engine!.joinChannel(
        token: tok,
        channelId: channel,
        uid: userUid,
        options: const ChannelMediaOptions(
          channelProfile: ChannelProfileType.channelProfileCommunication,
          publishMicrophoneTrack: true,
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
          autoSubscribeAudio: true,
        ),
      );
    } catch (e) {
      debugPrint('[Agora] Failed to join channel: $e');
      _endCallAndNotifyServer();
      Get.snackbar('Call', 'Unable to establish audio connection. Please try again.');
    }
  }

  // ─── Duration Timer ──────────────────────────────────────────────────────

  void _startDurationTimer() {
    _durationTimer?.cancel();
    duration.value = 0;
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      // The clock stands still while the connection is being recovered
      if (!isReconnecting.value) duration.value++;
    });
  }

  // ─── Toggle Mute ─────────────────────────────────────────────────────────

  Future<void> toggleMute() async {
    if (state.value == CallState.idle) return;
    isMuted.value = !isMuted.value;
    // While waiting there is no call audio yet: the choice is kept and applied when the call connects
    if (_engine != null) {
      await _engine!.muteLocalAudioStream(isMuted.value);
    }
  }

  // ─── Toggle Speakerphone ─────────────────────────────────────────────────

  Future<void> toggleSpeaker() async {
    isSpeakerOn.value = !isSpeakerOn.value;

    // 1. If Agora engine is running (active call), update Agora speakerphone
    if (_engine != null) {
      try {
        // Update both default route AND current session for reliable device switching
        await _engine!.setDefaultAudioRouteToSpeakerphone(isSpeakerOn.value);
        await _engine!.setEnableSpeakerphone(isSpeakerOn.value);
      } catch (e) {
        debugPrint('[Call] Non-fatal Agora speakerphone warning: $e');
      }
    }

    // 2. If waiting audio is playing (queued/ringing screen), update its audio output & volume
    if (_waitingAudioPlayer != null) {
      await _applySpeakerToWaitingAudio();
    }
  }

  // ─── In-Call Chat ────────────────────────────────────────────────────────

  void openInCallChat() {
    if (stationId.value.isNotEmpty) {
      final targetRoute = '/chat/${stationId.value}';
      if (Get.currentRoute != targetRoute) {
        Get.toNamed(targetRoute);
      }
    }
  }

  // ─── End Call ────────────────────────────────────────────────────────────

  Future<void> endCall() async {
    if (state.value == CallState.idle) return;
    if (_isEndingCall) return;
    if (callId.value.isEmpty) {
      _endCallCleanup();
      return;
    }

    _isEndingCall = true;
    final callIdVal = callId.value;

    // 1. The user must stop being heard and see the call close NOW, whatever the network does.
    //    Remember the id first: if the app dies before the server hears about it, the next start finishes it.
    await SharedPrefs.setPendingEndCall(callIdVal);
    _endCallCleanup();

    // 2. Tell the server in the background (two tries). A new call request waits for this.
    _pendingEndFuture = _endOnServerQuietly(callIdVal).whenComplete(() {
      _pendingEndFuture = null;
      _isEndingCall = false;
      _refreshCreditBalance();
    });
  }

  // ─── Cancel Call ─────────────────────────────────────────────────────────

  Future<void> cancelCall() async {
    _stopWaitingAudio();
    if (state.value == CallState.idle) {
      _endCallCleanup();
      return;
    }

    // Request still in flight: leave now, requestCall() cancels the new call as soon as it exists
    if (state.value == CallState.requesting) {
      _cancelRequested = true;
      _endCallCleanup();
      return;
    }

    if (state.value != CallState.queued && state.value != CallState.connecting) return;
    if (callId.value.isEmpty) {
      _endCallCleanup();
      return;
    }

    // Close the call on screen at once; the server is told right after (with one retry) and a new call
    // request waits for it. The credit is refreshed from the server afterwards.
    final id = callId.value;
    _endCallCleanup();
    _pendingEndFuture = _cancelOnServer(id).whenComplete(() {
      _pendingEndFuture = null;
      _refreshCreditBalance();
    });
  }

  /// Cancel a queued call on the server. Retries once; failures are logged, never hidden by a fake refund.
  Future<void> _cancelOnServer(String id) async {
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        await ApiService.post(ApiEndpoints.callCancel, {'callId': id})
            .timeout(const Duration(seconds: 10));
        return;
      } catch (e) {
        debugPrint('[Call] Failed to cancel call (attempt ${attempt + 1}): $e');
        if (attempt == 0) await Future.delayed(const Duration(seconds: 1));
      }
    }
  }

  /// End the call on the server too. Used when the call was lost locally (audio dropped, app
  /// returned from background, join failed...). /call/end is idempotent, so it is safe even if
  /// the studio already ended the call. Without it the server keeps the call open and the user
  /// gets "You already have an active call" on the next attempt.
  void _endCallAndNotifyServer() {
    final id = callId.value;
    if (id.isNotEmpty) {
      unawaited(SharedPrefs.setPendingEndCall(id));
      _pendingEndFuture = _endOnServerQuietly(id).whenComplete(() {
        _pendingEndFuture = null;
        _refreshCreditBalance();
      });
    }
    _endCallCleanup();
  }

  Future<void> _endOnServerQuietly(String id) async {
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        await ApiService.post(ApiEndpoints.callEnd, {'callId': id})
            .timeout(const Duration(seconds: 10));
        if (SharedPrefs.getPendingEndCall() == id) await SharedPrefs.setPendingEndCall(null);
        return;
      } on ApiException catch (e) {
        // The server answered: it knows the call (or already ended it). Nothing more to retry.
        debugPrint('[Call] Server refused end-call: $e');
        if (SharedPrefs.getPendingEndCall() == id) await SharedPrefs.setPendingEndCall(null);
        return;
      } catch (e) {
        debugPrint('[Call] Failed to end call on server (attempt ${attempt + 1}): $e');
        if (attempt == 0) await Future.delayed(const Duration(seconds: 2));
      }
    }
    // Still unsent: it stays in SharedPrefs and is retried on the next resync / app start
  }

  /// Sends a call-end that never reached the server (no signal at the time, or the app was closed).
  Future<void> _finishPendingEnd() async {
    final id = SharedPrefs.getPendingEndCall();
    if (id == null || id.isEmpty || id == callId.value) return;
    if (!SharedPrefs.isLoggedIn()) return;
    await _endOnServerQuietly(id);
  }

  /// The credit balance on screen always comes from the server (calls are refunded server-side).
  void _refreshCreditBalance() {
    try {
      if (Get.isRegistered<ChatController>()) {
        Get.find<ChatController>().fetchCreditBalance();
      }
    } catch (_) {}
  }

  // ─── Minimize / Expand ──────────────────────────────────────────────────

  void toggleMinimize() {
    isMinimized.value = !isMinimized.value;
  }

  // ─── Cleanup (re-entrancy safe) ─────────────────────────────────────────

  void _endCallCleanup({bool isDisposing = false}) {
    _stopWaitingAudio().then((_) => _restoreNormalAudio());
    // Always dismiss any open loading dialog (e.g. from requestCall)
    CustomProgressDialog.hide();
    _stopAudioInterruptionListener();
    _deactivateAudioSession();
    if (_isCleaningUp) return;
    _isCleaningUp = true;

    _durationTimer?.cancel();
    _durationTimer = null;
    _stopQueuePoll();
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _remoteDropTimer?.cancel();
    _remoteDropTimer = null;
    isReconnecting.value = false;

    final oldEngine = _engine;
    _engine = null;

    state.value = CallState.idle;
    callId.value = '';
    channelName.value = '';
    token.value = '';
    uid.value = 0;
    stationId.value = '';
    stationName.value = '';
    stationLogo.value = '';
    isStationActive.value = false;
    showName.value = '';
    operatorName.value = '';
    duration.value = 0;
    isMuted.value = false;
    isSpeakerOn.value = true;
    isMinimized.value = false;
    errorMessage.value = '';

    _isCleaningUp = false;

    if (!isDisposing) {
      _listenSocketEvents();

      // Credits may have been refunded by the server (not answered / timed out / show ended)
      _refreshCreditBalance();

      // Refresh Call History immediately upon call end
      try {
        if (Get.isRegistered<CallHistoryController>()) {
          Get.find<CallHistoryController>().fetchCalls(refresh: true);
        }
      } catch (_) {}

      // Dismiss any open call dialogs and pop call screen cleanly
      try {
        Get.until((route) => route.settings.name != AppRoutes.call && route.settings.name != AppRoutes.callQueue);
      } catch (_) {
        if (Get.currentRoute == AppRoutes.call || Get.currentRoute == AppRoutes.callQueue) {
          if (Get.context != null && Navigator.canPop(Get.context!)) {
            Get.back();
          }
        }
      }
    }

    _engineCleanupFuture = _cleanupOldEngine(oldEngine);
  }

  Future<void> _cleanupOldEngine(RtcEngine? engine) async {
    if (engine == null) return;
    try {
      if (_eventHandler != null) {
        engine.unregisterEventHandler(_eventHandler!);
      }
      await engine.leaveChannel();
      await engine.release();
    } catch (e) {
      debugPrint('[Agora] Cleanup error: $e');
    }
    _eventHandler = null;
  }

  // ─── Recovery helpers ────────────────────────────────────────────────────

  /// Logout: drop any call without touching screens. The server is told with the token that is still valid.
  Future<void> forceReset() async {
    final id = callId.value;
    if (id.isNotEmpty && state.value != CallState.idle) {
      unawaited(_endOnServerQuietly(id));
    }
    _cancelRequested = false;
    _endCallCleanup(isDisposing: true);
  }

  void _startQueuePoll() {
    _queuePollTimer?.cancel();
    _queuePollTimer = Timer.periodic(const Duration(seconds: 15), (_) => _resyncCallState());
  }

  void _stopQueuePoll() {
    _queuePollTimer?.cancel();
    _queuePollTimer = null;
  }

  /// A request got no answer. Did the server create the call anyway?
  Future<bool> _recoverRequestedCall(String requestedStationId) async {
    try {
      final response = await ApiService.get(ApiEndpoints.callActive).timeout(const Duration(seconds: 10));
      final data = ApiService.handleResponse(response)['data'];
      if (data is! Map) return false; // no call on the server: the request really failed
      final recoveredId = (data['callId'] ?? '').toString();
      if (recoveredId.isEmpty || (data['stationId'] ?? '').toString() != requestedStationId) return false;

      // The user pressed Cancel while we did not know: close the call that exists
      if (_cancelRequested) {
        _cancelRequested = false;
        await _cancelOnServer(recoveredId);
        _refreshCreditBalance();
        return false;
      }

      debugPrint('[Call] Recovered call $recoveredId after a lost response');
      callId.value = recoveredId;
      channelName.value = (data['channelName'] ?? '').toString();
      CustomProgressDialog.hide();
      if (data['status'] == 'answered') {
        operatorName.value = (data['operatorName'] ?? 'Operator').toString();
        state.value = CallState.connecting;
        unawaited(_joinCallAndGetToken());
      } else {
        state.value = CallState.queued;
        _startWaitingAudio();
        _startQueuePoll();
      }
      _refreshCreditBalance();
      return true;
    } catch (e) {
      debugPrint('[Call] Could not check for an existing call: $e');
      return false;
    }
  }

  /// While waiting for an operator: compare with the server. Fixes a missed "accepted"/"ended" socket event.
  Future<void> _resyncCallState() async {
    if (_isResyncing) return;
    if (state.value != CallState.queued && state.value != CallState.connecting) return;
    if (callId.value.isEmpty) return;

    _isResyncing = true;
    final knownId = callId.value;
    try {
      final response = await ApiService.get(ApiEndpoints.callActive).timeout(const Duration(seconds: 10));
      // The state may have changed while we were asking
      if (callId.value != knownId) return;

      final data = ApiService.handleResponse(response)['data'];
      if (data is! Map || (data['callId'] ?? '').toString() != knownId) {
        // The server no longer has this call: it was ended or cancelled while we were not listening
        if (state.value == CallState.queued || state.value == CallState.connecting) {
          _endCallCleanup();
          Get.snackbar('Call', 'Your call ended. Any unused Studio Credit was refunded.');
        }
        return;
      }

      if (data['status'] == 'answered' && state.value == CallState.queued) {
        // The operator accepted, we just did not hear about it
        await VoicePlaybackManager.instance.stopAll();
        _stopQueuePoll();
        await _stopWaitingAudio();
        channelName.value = (data['channelName'] ?? channelName.value).toString();
        operatorName.value = (data['operatorName'] ?? 'Operator').toString();
        state.value = CallState.connecting;
        unawaited(_joinCallAndGetToken());
      }
    } catch (e) {
      debugPrint('[Call] Resync skipped: $e');
    } finally {
      _isResyncing = false;
    }
  }

  void _showMicrophoneSettingsDialog() {
    Get.dialog(
      AlertDialog(
        title: const Text('Microphone is blocked'),
        content: const Text(
          'Calls need the microphone. Open the app settings and allow Microphone access, then try again.',
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Not now')),
          TextButton(
            onPressed: () {
              Get.back();
              openAppSettings();
            },
            child: const Text('Open settings'),
          ),
        ],
      ),
    );
  }

  // ─── Helpers ─────────────────────────────────────────────────────────────

  void _verifyCallSurvival() {
    if (state.value != CallState.active && state.value != CallState.connecting) {
      return;
    }

    if (_engine == null) {
      debugPrint('[Call] Agora engine was destroyed in background');
      _endCallAndNotifyServer();
      Get.snackbar(
        'Call Disconnected',
        'Your call was disconnected while in the background.',
      );
      return;
    }

    _engine!.getConnectionState().then((connectionState) {
      if (state.value != CallState.active && state.value != CallState.connecting) {
        return;
      }
      debugPrint('[Call] Agora connection state on resume: $connectionState');
      if (connectionState != ConnectionStateType.connectionStateConnected &&
          connectionState != ConnectionStateType.connectionStateConnecting) {
        _endCallAndNotifyServer();
        Get.snackbar(
          'Call Disconnected',
          'Your call lost connection while in the background.',
        );
      }
    }).catchError((e) {
      debugPrint('[Call] Failed to check connection state: $e');
    });
  }

  String get durationFormatted {
    final h = duration.value ~/ 3600;
    final m = (duration.value % 3600) ~/ 60;
    final s = duration.value % 60;
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  bool get isActive => state.value != CallState.idle;
}
