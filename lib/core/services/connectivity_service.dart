import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/services/socket_service.dart';
import 'package:studiopass/core/services/notification_service.dart';

class ConnectivityService extends GetxService {
  static ConnectivityService get to => Get.find();

  final _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  final isConnected = true.obs;

  bool _wasDisconnected = false;

  @override
  void onInit() {
    super.onInit();
    _startMonitoring();
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }

  void _startMonitoring() {
    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      final result = results.isNotEmpty ? results.first : ConnectivityResult.none;
      final connected = result != ConnectivityResult.none;

      debugPrint('[Connectivity] Network changed: $result (connected: $connected)');

      if (connected && _wasDisconnected) {
        // Network recovered — reconnect socket and retry FCM token
        debugPrint('[Connectivity] Network recovered, reconnecting...');
        SocketService.connect();
        NotificationService.retryTokenSend();
      }

      _wasDisconnected = !connected;
      isConnected.value = connected;
    });
  }

  /// Check current connectivity status
  Future<bool> checkConnection() async {
    final results = await _connectivity.checkConnectivity();
    final result = results.isNotEmpty ? results.first : ConnectivityResult.none;
    return result != ConnectivityResult.none;
  }
}
