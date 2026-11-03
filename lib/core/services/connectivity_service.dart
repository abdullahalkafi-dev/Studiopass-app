import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/services/app_resync.dart';
import 'package:studiopass/core/services/network_health.dart';
import 'package:studiopass/core/services/notification_service.dart';
import 'package:studiopass/core/services/shared_prefs.dart';
import 'package:studiopass/core/services/socket_service.dart';

class ConnectivityService extends GetxService with WidgetsBindingObserver {
  static ConnectivityService get to => Get.find();

  final _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Worker? _healthWorker;
  Worker? _interfaceWorker;

  /// A network interface (Wi-Fi, mobile data...) is up. Says nothing about the internet behind it.
  final isConnected = true.obs;

  /// What the screens should use: an interface is up AND the server really answered recently.
  final isOnline = true.obs;

  /// The last few requests were all very slow (poor 2G/3G): show a "slow connection" hint.
  RxBool get isSlow => NetworkHealth.slow;

  bool _wasDisconnected = false;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);

    // Start from the real state, not from an assumption: the app may be opened offline
    checkConnection().then((connected) {
      isConnected.value = connected;
      _wasDisconnected = !connected;
    });

    _startMonitoring();

    void recompute() => isOnline.value = isConnected.value && NetworkHealth.reachable.value;
    _interfaceWorker = ever(isConnected, (_) => recompute());
    _healthWorker = ever(NetworkHealth.reachable, (_) => recompute());
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _subscription?.cancel();
    _interfaceWorker?.dispose();
    _healthWorker?.dispose();
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (!SharedPrefs.isLoggedIn()) return;
    // Back from the background: the socket may have died and messages/calls may have been missed
    SocketService.connect();
    AppResync.trigger('app-resumed');
  }

  bool _hasNetwork(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none);

  void _startMonitoring() {
    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      final connected = _hasNetwork(results);

      debugPrint('[Connectivity] Network changed: $results (connected: $connected)');

      if (connected && _wasDisconnected) {
        // Network recovered — reconnect socket, retry FCM token, refetch what was missed
        debugPrint('[Connectivity] Network recovered, reconnecting...');
        SocketService.connect();
        NotificationService.retryTokenSend();
        AppResync.trigger('network-recovered');
      }

      _wasDisconnected = !connected;
      isConnected.value = connected;
    });
  }

  /// Check current connectivity status
  Future<bool> checkConnection() async {
    final results = await _connectivity.checkConnectivity();
    return _hasNetwork(results);
  }
}
