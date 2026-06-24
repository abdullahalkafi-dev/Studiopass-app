import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:studiopass/core/services/shared_prefs.dart';

class SocketService {
  static io.Socket? _socket;
  static final StreamController<Map<String, dynamic>> _messageController =
      StreamController<Map<String, dynamic>>.broadcast();

  static Stream<Map<String, dynamic>> get onNewMessage => _messageController.stream;

  static String get _baseUrl => dotenv.get(
    'BASE_URL',
    fallback: 'http://10.0.2.2:5003',
  );

  static bool get isConnected => _socket?.connected ?? false;

  static void connect() {
    if (_socket?.connected == true) return;

    final token = SharedPrefs.getToken();
    if (token == null) {
      debugPrint('Socket: No auth token, skipping connection');
      return;
    }

    _socket = io.io(
      _baseUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .enableAutoConnect()
          .enableReconnection()
          .setReconnectionDelay(3000)
          .setAuth({'token': token})
          .build(),
    );

    _socket!.onConnect((_) {
      debugPrint('Socket: Connected');
    });

    _socket!.onDisconnect((_) {
      debugPrint('Socket: Disconnected');
    });

    _socket!.onConnectError((error) {
      debugPrint('Socket: Connection error: $error');
    });

    _socket!.on('new-message', (data) {
      debugPrint('Socket: New message received');
      if (data is Map<String, dynamic>) {
        _messageController.add(data);
      }
    });

    _socket!.on('error', (data) {
      debugPrint('Socket: Error event: $data');
    });
  }

  static void joinStation(String stationId) {
    if (_socket?.connected == true) {
      _socket!.emit('join-station', stationId);
      debugPrint('Socket: Joined station room $stationId');
    }
  }

  static void leaveStation(String stationId) {
    if (_socket?.connected == true) {
      _socket!.emit('leave-station', stationId);
      debugPrint('Socket: Left station room $stationId');
    }
  }

  static void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
  }

  static void dispose() {
    _messageController.close();
    disconnect();
  }
}
