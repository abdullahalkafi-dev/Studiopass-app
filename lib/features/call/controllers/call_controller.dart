import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/services/socket_service.dart';

enum CallState {
  idle,
  requesting,
  queued,
  connecting,
  active,
}

class CallController extends GetxController {
  static CallController get to => Get.find();

  // ─── State ───────────────────────────────────────────────────────────────
  final state = CallState.idle.obs;
  final callId = ''.obs;
  final channelName = ''.obs;
  final token = ''.obs;
  final stationName = ''.obs;
  final showName = ''.obs;
  final operatorName = ''.obs;
  final duration = 0.obs;
  final isMuted = false.obs;
  final errorMessage = ''.obs;
  final isMinimized = false.obs;

  // ─── Agora ───────────────────────────────────────────────────────────────
  RtcEngine? _engine;
  Timer? _durationTimer;

  // ─── Agora App ID ────────────────────────────────────────────────────────
  String get _agoraAppId => dotenv.get('AGORA_APP_ID', fallback: '');

  // ─── Listeners ───────────────────────────────────────────────────────────
  StreamSubscription? _callAcceptedSub;
  StreamSubscription? _callEndedSub;
  StreamSubscription? _callRemovedSub;
  StreamSubscription? _callCancelledSub;

  @override
  void onInit() {
    super.onInit();
    _listenSocketEvents();
  }

  @override
  void onClose() {
    _endCallCleanup();
    super.onClose();
  }

  // ─── Socket Listeners ────────────────────────────────────────────────────

  void _listenSocketEvents() {
    _callAcceptedSub = SocketService.onCallAccepted.listen((data) {
      final incomingCallId = data['callId'] as String?;
      if (incomingCallId != null && incomingCallId == callId.value) {
        final chName = data['channelName'] as String? ?? '';
        final tok = data['token'] as String? ?? '';
        final opName = data['operatorName'] as String? ?? 'Operator';

        channelName.value = chName;
        token.value = tok;
        operatorName.value = opName;
        state.value = CallState.connecting;

        // Navigate from queue screen to call screen
        if (Get.currentRoute == '/call/queue') {
          Get.offAllNamed('/call');
        }

        // Join Agora channel
        _joinAgoraChannel(chName, tok);
      }
    });

    _callEndedSub = SocketService.onCallEnded.listen((data) {
      final endedCallId = data['callId'] as String?;
      if (endedCallId != null && endedCallId == callId.value) {
        final reason = data['reason'] as String? ?? '';
        _endCallCleanup();
        if (reason == 'timeout') {
          Get.snackbar('Call', 'No operator available. Please try again later.',
              snackPosition: SnackPosition.BOTTOM);
        } else if (reason == 'join_timeout') {
          Get.snackbar('Call', 'Connection could not be established.',
              snackPosition: SnackPosition.BOTTOM);
        } else if (reason == 'operator_disconnected') {
          Get.snackbar('Call', 'Operator disconnected.',
              snackPosition: SnackPosition.BOTTOM);
        }
      }
    });

    // Operator removed the call from queue (e.g., rejected or timed out on station side)
    _callRemovedSub = SocketService.onCallRemoved.listen((data) {
      final removedCallId = data['callId'] as String?;
      if (removedCallId != null && removedCallId == callId.value) {
        _endCallCleanup();
        Get.snackbar('Call', 'Call was removed.',
            snackPosition: SnackPosition.BOTTOM);
      }
    });

    // User's queued call was cancelled (e.g., operator cancelled, or queue timeout)
    _callCancelledSub = SocketService.onCallCancelled.listen((data) {
      final cancelledCallId = data['callId'] as String?;
      if (cancelledCallId != null && cancelledCallId == callId.value) {
        _endCallCleanup();
        Get.snackbar('Call', 'Call cancelled.',
            snackPosition: SnackPosition.BOTTOM);
      }
    });
  }

  // ─── Request Call ────────────────────────────────────────────────────────

  Future<void> requestCall({
    required String stationId,
    required String stationDisplayName,
    required String activeShowName,
  }) async {
    if (state.value != CallState.idle) return;

    state.value = CallState.requesting;
    stationName.value = stationDisplayName;
    showName.value = activeShowName;
    errorMessage.value = '';

    try {
      final response = await ApiService.post(
        ApiEndpoints.callRequest,
        {'stationId': stationId},
      );
      final result = ApiService.handleResponse(response);

      if (result['success'] == true) {
        final data = result['data'];
        callId.value = data['callId'] ?? '';
        channelName.value = data['channelName'] ?? '';
        state.value = CallState.queued;
      } else {
        state.value = CallState.idle;
        errorMessage.value = result['message'] ?? 'Failed to request call';
        Get.snackbar('Call', errorMessage.value,
            snackPosition: SnackPosition.BOTTOM);
      }
    } catch (e) {
      state.value = CallState.idle;
      final errorMsg = e.toString();
      if (errorMsg.contains('Insufficient credits')) {
        errorMessage.value = 'You don\'t have enough credits to make a call.';
      } else if (errorMsg.contains('No active show')) {
        errorMessage.value = 'No active show right now. Try again during show hours.';
      } else if (errorMsg.contains('No operators online')) {
        errorMessage.value = 'No operators online. Please try again later.';
      } else if (errorMsg.contains('already have an active call')) {
        errorMessage.value = 'You already have an active call.';
      } else {
        errorMessage.value = 'Failed to request call. Please try again.';
      }
      Get.snackbar('Call', errorMessage.value,
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  // ─── Join Agora Channel ──────────────────────────────────────────────────

  Future<void> _joinAgoraChannel(String channel, String tok) async {
    try {
      _engine = createAgoraRtcEngine();
      await _engine!.initialize(RtcEngineContext(
        appId: _agoraAppId,
        channelProfile: ChannelProfileType.channelProfileCommunication,
      ));

      _engine!.registerEventHandler(RtcEventHandler(
        onJoinChannelSuccess: (connection, elapsed) async {
          debugPrint('[Agora] Joined channel: ${connection.channelName}');
          state.value = CallState.active;
          _startDurationTimer();

          // Confirm join to server (clears join-confirmation timeout)
          try {
            await ApiService.post(ApiEndpoints.callJoin, {'callId': callId.value});
          } catch (e) {
            debugPrint('[Call] Failed to confirm join: $e');
          }
        },
        onUserJoined: (uid, elapsed) {
          debugPrint('[Agora] Remote user joined: $uid');
        },
        onUserOffline: (uid, reason) {
          debugPrint('[Agora] Remote user offline: $uid, reason: $reason');
          _endCallCleanup();
          Get.snackbar('Call', 'Call ended.',
              snackPosition: SnackPosition.BOTTOM);
        },
        onError: (errType, msg) {
          debugPrint('[Agora] Error: $errType, $msg');
          _endCallCleanup();
        },
      ));

      await _engine!.enableAudio();
      await _engine!.joinChannel(
        token: tok,
        channelId: channel,
        uid: 0,
        options: const ChannelMediaOptions(
          channelProfile: ChannelProfileType.channelProfileCommunication,
          audioScenario: AudioScenarioType.audioScenarioDefault,
        ),
      );
    } catch (e) {
      debugPrint('[Agora] Failed to join: $e');
      _endCallCleanup();
      Get.snackbar('Call', 'Failed to connect. Please try again.',
          snackPosition: SnackPosition.BOTTOM);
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
    isMuted.value = !isMuted.value;
    await _engine?.muteLocalAudioStream(isMuted.value);
  }

  // ─── End Call ────────────────────────────────────────────────────────────

  Future<void> endCall() async {
    if (callId.value.isEmpty) {
      _endCallCleanup();
      return;
    }

    try {
      await ApiService.post(ApiEndpoints.callEnd, {'callId': callId.value});
    } catch (e) {
      debugPrint('[Call] Failed to end call: $e');
    }
    _endCallCleanup();
  }

  // ─── Cancel Call ─────────────────────────────────────────────────────────

  Future<void> cancelCall() async {
    if (callId.value.isEmpty) {
      _endCallCleanup();
      return;
    }

    try {
      await ApiService.post(ApiEndpoints.callCancel, {'callId': callId.value});
    } catch (e) {
      debugPrint('[Call] Failed to cancel call: $e');
    }
    _endCallCleanup();
  }

  // ─── Minimize / Expand ──────────────────────────────────────────────────

  void toggleMinimize() {
    isMinimized.value = !isMinimized.value;
  }

  // ─── Cleanup ─────────────────────────────────────────────────────────────

  void _endCallCleanup() {
    _durationTimer?.cancel();
    _cleanupAgora();
    state.value = CallState.idle;
    callId.value = '';
    channelName.value = '';
    token.value = '';
    operatorName.value = '';
    duration.value = 0;
    isMuted.value = false;
    isMinimized.value = false;
    errorMessage.value = '';
  }

  Future<void> _cleanupAgora() async {
    try {
      await _engine?.leaveChannel();
      await _engine?.release();
    } catch (e) {
      debugPrint('[Agora] Cleanup error: $e');
    }
    _engine = null;
  }

  // ─── Helpers ─────────────────────────────────────────────────────────────

  String get durationFormatted {
    final h = duration.value ~/ 3600;
    final m = (duration.value % 3600) ~/ 60;
    final s = duration.value % 60;
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  bool get isActive => state.value == CallState.active ||
      state.value == CallState.connecting;
}
