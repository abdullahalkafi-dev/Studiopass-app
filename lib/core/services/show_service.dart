import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/services/app_resync.dart';
import 'package:studiopass/core/services/socket_service.dart';

class ShowModel {
  final String id;
  final String name;
  final int timeRemainingMinutes;
  final bool isChannel;

  ShowModel({
    required this.id,
    required this.name,
    required this.timeRemainingMinutes,
    this.isChannel = false,
  });

  factory ShowModel.fromJson(Map<String, dynamic> json) {
    return ShowModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      timeRemainingMinutes: json['timeRemainingMinutes'] ?? 0,
      isChannel: json['isChannel'] ?? false,
    );
  }
}

class ShowService extends GetxService {
  static ShowService get to => Get.find();

  final currentShow = Rxn<ShowModel>();
  final isActive = false.obs;
  final isChannel = false.obs;
  final isPolling = false.obs;
  final hasLoaded = false.obs;

  /// The last attempt to learn the show state failed (no network / server error). The state is then
  /// UNKNOWN, not "offline": screens must not tell the listener that the station is off air.
  final fetchFailed = false.obs;
  bool get wasStoppedManually => _isManualStop;
  bool _isManualStop = false;

  String _stationId = '';
  Timer? _pollTimer;
  StreamSubscription? _showStartedSub;
  StreamSubscription? _showEndedSub;
  StreamSubscription? _resyncSub;

  // Deduplication: prevent concurrent fetches
  bool _isFetching = false;
  DateTime? _lastFetchAt;
  static const _minFetchInterval = Duration(seconds: 5);

  @override
  void onClose() {
    stopTracking();
    super.onClose();
  }

  void startTracking(String stationId) {
    stopTracking();
    _stationId = stationId;
    isPolling.value = true;

    // Listen to socket events
    _showStartedSub = SocketService.onShowStarted.listen((data) {
      if (data['stationId'] == _stationId) {
        debugPrint('ShowService: Show started via socket');
        _fetchActiveShow(force: true);
      }
    });

    _showEndedSub = SocketService.onShowEnded.listen((data) {
      if (data['stationId'] == _stationId) {
        debugPrint('ShowService: Show ended via socket');
        _fetchActiveShow(force: true);
      }
    });

    // Network / socket came back or the app returned: the show may have changed meanwhile
    _resyncSub = AppResync.stream.listen((_) => _fetchActiveShow(force: true));

    // Initial fetch
    _fetchActiveShow(force: true);

    // Poll every 60 seconds as fallback
    _pollTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      _fetchActiveShow();
    });
  }

  void stopTracking() {
    _isManualStop = true;
    _pollTimer?.cancel();
    _pollTimer = null;
    _showStartedSub?.cancel();
    _showStartedSub = null;
    _showEndedSub?.cancel();
    _showEndedSub = null;
    _resyncSub?.cancel();
    _resyncSub = null;
    fetchFailed.value = false;
    isPolling.value = false;
    hasLoaded.value = false;
    currentShow.value = null;
    isActive.value = false;
    isChannel.value = false;
    _isManualStop = false;
  }

  Future<void> _fetchActiveShow({bool force = false}) async {
    if (_stationId.isEmpty) return;

    // Deduplication: skip if recently fetched (unless forced by socket event)
    if (!force && _isFetching) return;
    if (!force && _lastFetchAt != null &&
        DateTime.now().difference(_lastFetchAt!) < _minFetchInterval) return;

    _isFetching = true;
    try {
      final response = await ApiService.get(
        ApiEndpoints.activeShow(_stationId),
      );
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        final showData = result['data'];
        if (showData != null) {
          final show = ShowModel.fromJson(showData);
          final wasActive = isActive.value;
          currentShow.value = show;
          isChannel.value = show.isChannel;
          isActive.value = true;

          // Notify if transitioned from inactive to active
          if (!wasActive) {
            debugPrint('ShowService: Show is now active: ${show.name}');
          }
        } else {
          final wasActive = isActive.value;
          currentShow.value = null;
          isActive.value = false;
          isChannel.value = false;

          // Notify if transitioned from active to inactive
          if (wasActive) {
            debugPrint('ShowService: Show ended, no active show');
          }
        }
        hasLoaded.value = true;
        fetchFailed.value = false;
        _lastFetchAt = DateTime.now();
      }
    } catch (e) {
      debugPrint('ShowService: Error fetching active show: $e');
      hasLoaded.value = true;
      fetchFailed.value = true;
    } finally {
      _isFetching = false;
    }
  }

  /// Ask again now (used by the "couldn't check" banner).
  Future<void> refresh() => _fetchActiveShow(force: true);

  String? get showName => currentShow.value?.name;
  int get timeRemaining => currentShow.value?.timeRemainingMinutes ?? 0;
}
