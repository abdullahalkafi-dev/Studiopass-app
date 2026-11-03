import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/services/app_resync.dart';
import 'package:studiopass/core/services/session_manager.dart';
import 'package:studiopass/core/services/shared_prefs.dart';

class SocketService {
  static io.Socket? _socket;
  static Timer? _pingTimer;
  static StreamController<Map<String, dynamic>> _messageController =
      StreamController<Map<String, dynamic>>.broadcast();
  static StreamController<Map<String, dynamic>> _userMessageController =
      StreamController<Map<String, dynamic>>.broadcast();
  static StreamController<Map<String, dynamic>> _showStartedController =
      StreamController<Map<String, dynamic>>.broadcast();
  static StreamController<Map<String, dynamic>> _showEndedController =
      StreamController<Map<String, dynamic>>.broadcast();
  static StreamController<Map<String, dynamic>> _messageApprovedController =
      StreamController<Map<String, dynamic>>.broadcast();
  static StreamController<Map<String, dynamic>> _messageRejectedController =
      StreamController<Map<String, dynamic>>.broadcast();
  static StreamController<Map<String, dynamic>> _messageSentToOutputController =
      StreamController<Map<String, dynamic>>.broadcast();
  static StreamController<Map<String, dynamic>> _incomingCallController =
      StreamController<Map<String, dynamic>>.broadcast();
  static StreamController<Map<String, dynamic>> _callAcceptedController =
      StreamController<Map<String, dynamic>>.broadcast();
  static StreamController<Map<String, dynamic>> _callEndedController =
      StreamController<Map<String, dynamic>>.broadcast();
  static StreamController<Map<String, dynamic>> _callRemovedController =
      StreamController<Map<String, dynamic>>.broadcast();
  static StreamController<Map<String, dynamic>> _callCancelledController =
      StreamController<Map<String, dynamic>>.broadcast();
  static StreamController<Map<String, dynamic>> _notificationController =
      StreamController<Map<String, dynamic>>.broadcast();
  static StreamController<Map<String, dynamic>> _supportMessageController =
      StreamController<Map<String, dynamic>>.broadcast();

  /// Track current station room for reconnect rejoin
  static String? _currentStationId;

  /// True while the first handshake is in flight (prevents dispose-flap)
  static bool _isConnecting = false;

  /// True once the socket has been connected at least once in this run (tells a reconnect from the first connect)
  static bool _hasConnectedBefore = false;

  /// Consecutive rejections of our token by the server; stops the refresh loop for a token that cannot be fixed
  static int _authFailures = 0;
  static bool _recoveringAuth = false;

  /// Keeps trying to connect while signed in, even after the library gave up or a rejection ended the attempt
  static Timer? _watchdog;

  static Stream<Map<String, dynamic>> get onNewMessage => _messageController.stream;
  static Stream<Map<String, dynamic>> get onNewUserMessage => _userMessageController.stream;
  static Stream<Map<String, dynamic>> get onShowStarted => _showStartedController.stream;
  static Stream<Map<String, dynamic>> get onShowEnded => _showEndedController.stream;
  static Stream<Map<String, dynamic>> get onMessageApproved => _messageApprovedController.stream;
  static Stream<Map<String, dynamic>> get onMessageRejected => _messageRejectedController.stream;
  static Stream<Map<String, dynamic>> get onMessageSentToOutput => _messageSentToOutputController.stream;
  static Stream<Map<String, dynamic>> get onIncomingCall => _incomingCallController.stream;
  static Stream<Map<String, dynamic>> get onCallAccepted => _callAcceptedController.stream;
  static Stream<Map<String, dynamic>> get onCallEnded => _callEndedController.stream;
  static Stream<Map<String, dynamic>> get onCallRemoved => _callRemovedController.stream;
  static Stream<Map<String, dynamic>> get onCallCancelled => _callCancelledController.stream;
  static Stream<Map<String, dynamic>> get onNotification => _notificationController.stream;
  static Stream<Map<String, dynamic>> get onSupportMessage => _supportMessageController.stream;

  /// Socket URL — strip /api/v1 from BASE_URL since socket.io connects to root
  static String get _baseUrl {
    final raw = dotenv.get('BASE_URL', fallback: 'http://10.0.2.2:5003');
    return raw.replaceAll(RegExp(r'/api/v[0-9]+$'), '');
  }

  static bool get isConnected => _socket?.connected ?? false;

  static void connect() {
    // Recreate controllers if they were closed (e.g., after dispose)
    if (_messageController.isClosed ||
        _callAcceptedController.isClosed ||
        _notificationController.isClosed ||
        _supportMessageController.isClosed) {
      _recreateControllers();
    }

    if (_socket != null) {
      // Live or mid-handshake — never dispose (that caused connect→drop→reconnect)
      if (_socket!.connected || _isConnecting) {
        debugPrint('[Socket] Already connected/connecting — skip');
        return;
      }
      // Exists but dropped: try manager reconnect first; only rebuild if that fails
      debugPrint('[Socket] Socket exists but disconnected — reconnecting');
      try {
        // The handshake token was captured when the socket was created and may be long expired
        final freshToken = SharedPrefs.getToken();
        if (freshToken != null && freshToken.isNotEmpty) {
          _socket!.auth = {'token': freshToken};
        }
        // connect() alone waits for the manager's back-off timer (up to 30 s; measured +7 s after the network
        // came back). Closing first resets the back-off so the attempt happens now. The event handlers stay.
        _socket!.disconnect();
        _socket!.connect();
        return;
      } catch (e) {
        debugPrint('[Socket] Reconnect failed, recreating: $e');
        try {
          _socket?.dispose();
        } catch (_) {}
        _socket = null;
      }
    }

    final token = SharedPrefs.getToken();
    if (token == null) {
      debugPrint('[Socket] No auth token, skipping connection');
      return;
    }

    final url = _baseUrl;
    debugPrint('[Socket] Connecting to: $url');

    _isConnecting = true;
    _socket = io.io(
      url,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .enableAutoConnect()
          .enableReconnection()
          .setReconnectionDelay(3000)
          .setReconnectionDelayMax(30000)
          // No attempt limit: a phone that is offline for an hour must still reconnect when it is back
          .setAuth({'token': token})
          .build(),
    );

    _startWatchdog();

    _socket!.onConnect((_) {
      _isConnecting = false;
      _authFailures = 0;
      debugPrint('[Socket] Connected: ${_socket!.id}');
      _startPing();

      // Back after a gap: everything that happened meanwhile must be fetched again
      if (_hasConnectedBefore) AppResync.trigger('socket-reconnected');
      _hasConnectedBefore = true;

      // Rejoin station room on reconnect
      if (_currentStationId != null && _currentStationId!.isNotEmpty) {
        debugPrint('[Socket] Rejoining station room: $_currentStationId');
        _socket!.emit('join-station', _currentStationId);
      }
    });

    _socket!.onDisconnect((reason) {
      _isConnecting = false;
      debugPrint('[Socket] Disconnected: $reason');
      _stopPing();

      // "io server disconnect": the server closed us and the library will NOT reconnect by itself
      if (reason == 'io server disconnect') {
        unawaited(_recoverAfterServerDrop());
      }
    });

    _socket!.onConnectError((error) {
      _isConnecting = false;
      debugPrint('[Socket] Connection error: $error');
      unawaited(_handleConnectError(error));
    });

    // An administrator ended a device session. The event reaches every device of the user, so only
    // react when it is for this device (or for all of them).
    _socket!.on('force-logout', (data) {
      final target = data is Map ? data['sessionId']?.toString() : null;
      final mine = SessionManager.currentSessionId();
      if (target == null || target.isEmpty || target == mine) {
        debugPrint('[Socket] force-logout received');
        unawaited(SessionManager.logout(notifyServer: false));
      }
    });

    _socket!.onReconnectAttempt((_) {
      debugPrint('[Socket] Reconnect attempt, updating auth token...');
      final freshToken = SharedPrefs.getToken();
      if (freshToken != null && freshToken.isNotEmpty) {
        _socket?.auth = {'token': freshToken};
        if (_socket?.io.options != null) {
          _socket!.io.options!['auth'] = {'token': freshToken};
        }
      }
    });

    _socket!.onReconnect((_) {
      _isConnecting = false;
      debugPrint('[Socket] Reconnected: ${_socket!.id}');
      // onConnect already handles rejoin-station on reconnect
    });

    _socket!.onReconnectError((error) {
      debugPrint('[Socket] Reconnect error: $error');
    });

    // Station reply message (from station to user)
    _socket!.on('new-message', (data) {
      debugPrint('[Socket] new-message received: ${data != null ? (data is Map ? data.keys : data.runtimeType) : 'null'}');
      if (data is Map<String, dynamic>) {
        _messageController.add(data);
      } else {
        debugPrint('[Socket] new-message data is not Map: ${data.runtimeType}');
      }
    });

    // Message edited (user or station)
    _socket!.on('message-edited', (data) {
      debugPrint('[Socket] message-edited received');
      if (data is Map<String, dynamic>) {
        _messageController.add({
          'event': 'message-edited',
          ...data,
        });
      }
    });

    // Message deleted for everyone
    _socket!.on('message-deleted-for-everyone', (data) {
      debugPrint('[Socket] message-deleted-for-everyone received');
      if (data is Map<String, dynamic>) {
        _messageController.add({
          'event': 'message-deleted-for-everyone',
          ...data,
        });
      }
    });

    // New user message (from user to station — for staff viewers)
    _socket!.on('new-user-message', (data) {
      debugPrint('[Socket] new-user-message received');
      if (data is Map<String, dynamic>) {
        _userMessageController.add(data);
      }
    });

    _socket!.on('show-started', (data) {
      debugPrint('[Socket] show-started: $data');
      if (data is Map<String, dynamic>) {
        _showStartedController.add(data);
      }
    });

    _socket!.on('show-ended', (data) {
      debugPrint('[Socket] show-ended: $data');
      if (data is Map<String, dynamic>) {
        _showEndedController.add(data);
      }
    });

    // TV approval events
    _socket!.on('message-approved', (data) {
      debugPrint('[Socket] message-approved: $data');
      if (data is Map<String, dynamic>) {
        _messageApprovedController.add(data);
      }
    });

    _socket!.on('message-rejected', (data) {
      debugPrint('[Socket] message-rejected: $data');
      if (data is Map<String, dynamic>) {
        _messageRejectedController.add(data);
      }
    });

    _socket!.on('message-sent-to-output', (data) {
      debugPrint('[Socket] message-sent-to-output: $data');
      if (data is Map<String, dynamic>) {
        _messageSentToOutputController.add(data);
      }
    });

    _socket!.on('error', (data) {
      debugPrint('[Socket] error event: $data');
    });

    // ─── Call Events ───────────────────────────────────────────────────────
    _socket!.on('incoming-call', (data) {
      debugPrint('[Socket] incoming-call: $data');
      if (data is Map) {
        _incomingCallController.add(Map<String, dynamic>.from(data));
      }
    });

    _socket!.on('call-accepted', (data) {
      debugPrint('[Socket] call-accepted: $data');
      if (data is Map) {
        _callAcceptedController.add(Map<String, dynamic>.from(data));
      }
    });

    _socket!.on('call-ended', (data) {
      debugPrint('[Socket] call-ended: $data');
      if (data is Map) {
        _callEndedController.add(Map<String, dynamic>.from(data));
      }
    });

    _socket!.on('call-removed', (data) {
      debugPrint('[Socket] call-removed: $data');
      if (data is Map) {
        _callRemovedController.add(Map<String, dynamic>.from(data));
      }
    });

    _socket!.on('call-cancelled', (data) {
      debugPrint('[Socket] call-cancelled: $data');
      if (data is Map) {
        _callCancelledController.add(Map<String, dynamic>.from(data));
      }
    });

    // ─── Notification & Support Events ──────────────────────────────────
    _socket!.on('new-notification', (data) {
      debugPrint('[Socket] new-notification: $data');
      if (data is Map<String, dynamic>) {
        _notificationController.add(data);
      }
    });

    _socket!.on('new-support-message', (data) {
      debugPrint('[Socket] new-support-message: $data');
      if (data is Map<String, dynamic>) {
        _supportMessageController.add(data);
      }
    });
  }

  // ─── Connection recovery ────────────────────────────────────────────────

  static String? _errorCode(dynamic error) {
    if (error is Map) {
      final data = error['data'];
      if (data is Map && data['code'] != null) return data['code'].toString();
    }
    return null;
  }

  static String _errorText(dynamic error) =>
      (error is Map ? (error['message'] ?? '') : error).toString();

  static Future<void> _handleConnectError(dynamic error) async {
    final code = _errorCode(error);
    final text = _errorText(error);

    // The account or this device's session no longer exists: stop and sign out
    if (code == 'SESSION_REVOKED' || code == 'ACCOUNT_BLOCKED') {
      unawaited(SessionManager.logout(notifyServer: false));
      return;
    }

    // Token expired / unreadable (older servers send only the text)
    final tokenProblem = code == 'TOKEN_EXPIRED' ||
        code == 'INVALID_TOKEN' ||
        code == 'AUTH_REQUIRED' ||
        text.contains('Invalid token') ||
        text.contains('Authentication required');
    if (tokenProblem) await _recoverAfterServerDrop();
  }

  /// Get a fresh token, then connect again. Gives up after 3 rejections in a row so a token that
  /// cannot be fixed does not hammer the server; the next successful connect resets the count.
  static Future<void> _recoverAfterServerDrop() async {
    if (_recoveringAuth || !SharedPrefs.isLoggedIn()) return;
    _recoveringAuth = true;
    try {
      if (_authFailures >= 3) {
        debugPrint('[Socket] Token rejected 3 times in a row — waiting for the next sign-in or app start');
        return;
      }
      _authFailures++;

      final result = await ApiService.refreshSession();
      if (result == RefreshResult.rejected) {
        unawaited(SessionManager.logout(notifyServer: false));
        return;
      }
      // ok: new token. unavailable: try with what we have; the watchdog keeps trying.
      connect();
    } finally {
      _recoveringAuth = false;
    }
  }

  static void _startWatchdog() {
    _watchdog?.cancel();
    _watchdog = Timer.periodic(const Duration(seconds: 60), (_) {
      if (!SharedPrefs.isLoggedIn()) return;
      if (_socket != null && !_socket!.connected && !_isConnecting && !_recoveringAuth) {
        debugPrint('[Socket] Watchdog: not connected — reconnecting');
        connect();
      }
    });
  }

  static void joinSupportConversation(String conversationId) {
    if (_socket?.connected ?? false) {
      _socket!.emit('join-support-conversation', conversationId);
      debugPrint('[Socket] Joined support conversation $conversationId');
    }
  }

  static void leaveSupportConversation(String conversationId) {
    if (_socket?.connected ?? false) {
      _socket!.emit('leave-support-conversation', conversationId);
      debugPrint('[Socket] Left support conversation $conversationId');
    }
  }

  static void joinStation(String stationId) {
    _currentStationId = stationId;
    final connected = _socket?.connected ?? false;
    debugPrint('[Socket] joinStation($stationId) — connected: $connected');
    if (connected) {
      _socket!.emit('join-station', stationId);
      debugPrint('[Socket] Emitted join-station for $stationId');
    } else {
      debugPrint('[Socket] Cannot join station — socket not connected, attempting reconnect...');
      connect();
    }
  }

  static void leaveStation(String stationId) {
    if (_currentStationId == stationId) {
      _currentStationId = null;
    }
    if (_socket?.connected == true) {
      _socket!.emit('leave-station', stationId);
      debugPrint('[Socket] Left station room $stationId');
    }
  }

  static void disconnect() {
    debugPrint('[Socket] Disconnecting');
    _stopPing();
    _watchdog?.cancel();
    _watchdog = null;
    _hasConnectedBefore = false;
    _authFailures = 0;
    _isConnecting = false;
    _currentStationId = null;
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
  }

  static void dispose() {
    _stopPing();
    _messageController.close();
    _userMessageController.close();
    _showStartedController.close();
    _showEndedController.close();
    _messageApprovedController.close();
    _messageRejectedController.close();
    _messageSentToOutputController.close();
    _incomingCallController.close();
    _callAcceptedController.close();
    _callEndedController.close();
    _callRemovedController.close();
    _callCancelledController.close();
    _notificationController.close();
    _supportMessageController.close();
    disconnect();
  }

  /// Send periodic ping to refresh operator online status on server (Redis 60s TTL)
  static void _startPing() {
    _stopPing();
    _pingTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_socket?.connected == true) {
        _socket!.emit('ping');
      }
    });
  }

  static void _stopPing() {
    _pingTimer?.cancel();
    _pingTimer = null;
  }

  static void _recreateControllers() {
    _messageController = StreamController<Map<String, dynamic>>.broadcast();
    _userMessageController = StreamController<Map<String, dynamic>>.broadcast();
    _showStartedController = StreamController<Map<String, dynamic>>.broadcast();
    _showEndedController = StreamController<Map<String, dynamic>>.broadcast();
    _messageApprovedController = StreamController<Map<String, dynamic>>.broadcast();
    _messageRejectedController = StreamController<Map<String, dynamic>>.broadcast();
    _messageSentToOutputController = StreamController<Map<String, dynamic>>.broadcast();
    _incomingCallController = StreamController<Map<String, dynamic>>.broadcast();
    _callAcceptedController = StreamController<Map<String, dynamic>>.broadcast();
    _callEndedController = StreamController<Map<String, dynamic>>.broadcast();
    _callRemovedController = StreamController<Map<String, dynamic>>.broadcast();
    _callCancelledController = StreamController<Map<String, dynamic>>.broadcast();
    _notificationController = StreamController<Map<String, dynamic>>.broadcast();
    _supportMessageController = StreamController<Map<String, dynamic>>.broadcast();
  }
}
