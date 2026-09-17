import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:audio_session/audio_session.dart' as audioSession;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/services/socket_service.dart';
import 'package:studiopass/core/services/notification_service.dart';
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
  Future<void>? _engineCleanupFuture;

  // ─── Lifecycle ───────────────────────────────────────────────────────────
  bool _wasInCallBeforeBg = false;

  // ─── Agora App ID ────────────────────────────────────────────────────────
  String get _agoraAppId => dotenv.get('AGORA_APP_ID', fallback: '');

  // ─── Listeners ───────────────────────────────────────────────────────────
  StreamSubscription? _callAcceptedSub;
  StreamSubscription? _callEndedSub;
  StreamSubscription? _callRemovedSub;
  StreamSubscription? _callCancelledSub;
  StreamSubscription? _incomingCallSub;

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
            // Restore mic after interruption ends
            if (_engine != null && isMuted.value) {
              _engine!.muteLocalAudioStream(false);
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
  Future<void> _applySpeakerToWaitingAudio() async {
    if (_waitingAudioPlayer == null) return;
    try {
      await _waitingAudioPlayer!.setAudioContext(
        AudioContext(
          android: AudioContextAndroid(
            isSpeakerphoneOn: isSpeakerOn.value,
            stayAwake: false,
            contentType: AndroidContentType.music,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.none,
          ),
          iOS: AudioContextIOS(
            category: isSpeakerOn.value
                ? AVAudioSessionCategory.playback
                : AVAudioSessionCategory.playAndRecord,
            options: isSpeakerOn.value
                ? {}
                : {AVAudioSessionOptions.defaultToSpeaker},
          ),
        ),
      );
      await _waitingAudioPlayer!.setVolume(1.0);
    } catch (e) {
      debugPrint('[Call] Error updating waiting audio context/volume: $e');
    }
  }

  // ─── Waiting Audio Control ───────────────────────────────────────────────
  Future<void> _startWaitingAudio() async {
    try {
      await _stopWaitingAudio();
      _waitingAudioPlayer = AudioPlayer();
      await _waitingAudioPlayer!.setReleaseMode(ReleaseMode.stop);
      await _applySpeakerToWaitingAudio();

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
    NotificationService.onIncomingCallNotification = _handlePushIncomingCall;
    _listenSocketEvents();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _callAcceptedSub?.cancel();
    _callEndedSub?.cancel();
    _callRemovedSub?.cancel();
    _callCancelledSub?.cancel();
    _incomingCallSub?.cancel();
    _audioInterruptionSub?.cancel();
    _endCallCleanup(isDisposing: true);
    super.onClose();
  }

  // ─── App Lifecycle ──────────────────────────────────────────────────────

  void _handlePushIncomingCall(Map<String, dynamic> data) {
    final callerName = data['callerName'] as String? ?? 'Unknown';
    final showNameData = data['showName'] as String? ?? '';
    if (state.value == CallState.idle) {
      Get.snackbar(
        'Incoming Call',
        '$callerName wants to talk${showNameData.isNotEmpty ? ' during $showNameData' : ''}',
        duration: const Duration(seconds: 10),
      );
    }
  }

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
    _incomingCallSub?.cancel();

    _incomingCallSub = SocketService.onIncomingCall.listen((data) {
      // Ignore incoming call events if user is already in a call (outgoing or active)
      if (state.value != CallState.idle) return;
      debugPrint('[Call] Incoming call received via socket: $data');
      final callerName = data['callerName'] as String? ?? 'Unknown';
      final showNameData = data['showName'] as String? ?? '';
      Get.snackbar(
        'Incoming Call',
        '$callerName wants to talk${showNameData.isNotEmpty ? ' during $showNameData' : ''}',
        duration: const Duration(seconds: 10),
      );
    });

    _callAcceptedSub = SocketService.onCallAccepted.listen((data) async {
      final incomingCallId = data['callId'] as String?;
      if (incomingCallId != null &&
          incomingCallId == callId.value &&
          (state.value == CallState.queued || state.value == CallState.requesting)) {
        await VoicePlaybackManager.instance.stopAll();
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
        try {
          if (Get.isRegistered<ChatController>()) {
            Get.find<ChatController>().remainingMessages.value++;
          }
        } catch (_) {}
        _endCallCleanup();
        Get.snackbar('Call', 'Call cancelled. Credit refunded.');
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

    // Upfront Microphone Permission Check
    final micStatus = await Permission.microphone.request();
    if (!micStatus.isGranted) {
      debugPrint('[Call] Microphone permission denied upfront');
      Get.snackbar('Microphone Required', 'Microphone permission is required to make voice calls.');
      return false;
    }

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
        callId.value = data['callId'] ?? '';
        channelName.value = data['channelName'] ?? '';
        state.value = CallState.queued;
        _startWaitingAudio();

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
      state.value = CallState.idle;
      CustomProgressDialog.hide();
      final errorMsg = e.toString();
      if (errorMsg.contains('Insufficient credits')) {
        errorMessage.value = 'You don\'t have enough credits to make a call.';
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
                        backgroundColor: const Color(0xFF00B2FF),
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

  Future<void> _joinCallAndGetToken() async {
    try {
      final response = await ApiService.post(
        ApiEndpoints.callJoin,
        {'callId': callId.value},
      ).timeout(const Duration(seconds: 15));
      final result = ApiService.handleResponse(response);

      if (result['success'] == true) {
        final data = result['data'];
        final tok = data['token'] as String? ?? '';
        final userUid = data['userUid'] as int? ?? 0;
        final chName = data['channelName'] as String? ?? channelName.value;

        // Request microphone permission before joining
        final micStatus = await Permission.microphone.request();
        if (!micStatus.isGranted) {
          debugPrint('[Call] Microphone permission denied');
          _endCallCleanup();
          Get.snackbar('Call', 'Microphone permission is required for voice calls.');
          return;
        }

        token.value = tok;
        uid.value = userUid;
        channelName.value = chName;

        await _joinAgoraChannel(chName, tok, userUid);
      } else {
        _endCallCleanup();
        Get.snackbar('Call', result['message'] ?? 'Failed to connect.');
      }
    } catch (e) {
      debugPrint('[Call] Failed to get token: $e');
      _endCallCleanup();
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
        },
        onUserOffline: (connection, remoteUid, reason) {
          debugPrint('[Agora] Remote user offline: $remoteUid, reason: $reason');
          _endCallCleanup();
          final msg = reason == UserOfflineReasonType.userOfflineQuit
              ? 'Operator ended the call.'
              : 'Call ended.';
          Get.snackbar('Call', msg);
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
            _endCallCleanup();
            Get.snackbar('Call', 'Connection error ($errType). Please try again.');
          } else {
            debugPrint('[Agora] Transient error, keeping call alive: $errType');
          }
        },
      );
      _engine!.registerEventHandler(_eventHandler!);

      await _engine!.enableAudio();
      await _engine!.enableLocalAudio(true);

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
      _endCallCleanup();
      Get.snackbar('Call', 'Unable to establish audio connection. Please try again.');
    }
  }

  // ─── Duration Timer ──────────────────────────────────────────────────────

  void _startDurationTimer() {
    duration.value = 0;
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      duration.value++;
    });
  }

  // ─── Toggle Mute ─────────────────────────────────────────────────────────

  Future<void> toggleMute() async {
    if (_engine == null) return;
    isMuted.value = !isMuted.value;
    await _engine!.muteLocalAudioStream(isMuted.value);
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
    _stopWaitingAudio();
    final callIdVal = callId.value;
    state.value = CallState.idle;

    try {
      await ApiService.post(ApiEndpoints.callEnd, {'callId': callIdVal})
          .timeout(const Duration(seconds: 10));
    } catch (e) {
      debugPrint('[Call] Failed to end call: $e');
    }
    _isEndingCall = false;
    _endCallCleanup();
  }

  // ─── Cancel Call ─────────────────────────────────────────────────────────

  Future<void> cancelCall() async {
    _stopWaitingAudio();
    if (state.value == CallState.idle) {
      _endCallCleanup();
      return;
    }
    if (state.value != CallState.queued && state.value != CallState.connecting) return;
    if (callId.value.isEmpty) {
      _endCallCleanup();
      return;
    }

    try {
      await ApiService.post(ApiEndpoints.callCancel, {'callId': callId.value});
      try {
        if (Get.isRegistered<ChatController>()) {
          Get.find<ChatController>().remainingMessages.value++;
        }
      } catch (_) {}
    } catch (e) {
      debugPrint('[Call] Failed to cancel call: $e');
    }
    _endCallCleanup();
  }

  // ─── Minimize / Expand ──────────────────────────────────────────────────

  void toggleMinimize() {
    isMinimized.value = !isMinimized.value;
  }

  // ─── Cleanup (re-entrancy safe) ─────────────────────────────────────────

  void _endCallCleanup({bool isDisposing = false}) {
    _stopWaitingAudio();
    // Always dismiss any open loading dialog (e.g. from requestCall)
    CustomProgressDialog.hide();
    _stopAudioInterruptionListener();
    _deactivateAudioSession();
    if (_isCleaningUp) return;
    _isCleaningUp = true;

    _durationTimer?.cancel();
    _durationTimer = null;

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

  // ─── Helpers ─────────────────────────────────────────────────────────────

  void _verifyCallSurvival() {
    if (state.value != CallState.active && state.value != CallState.connecting) {
      return;
    }

    if (_engine == null) {
      debugPrint('[Call] Agora engine was destroyed in background');
      _endCallCleanup();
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
        _endCallCleanup();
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
