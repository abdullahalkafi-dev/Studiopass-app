import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/services/socket_service.dart';

class ShowModel {
  final String id;
  final String name;
  final int timeRemainingMinutes;

  ShowModel({
    required this.id,
    required this.name,
    required this.timeRemainingMinutes,
  });

  factory ShowModel.fromJson(Map<String, dynamic> json) {
    return ShowModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      timeRemainingMinutes: json['timeRemainingMinutes'] ?? 0,
    );
  }
}

class ShowService extends GetxService {
  static ShowService get to => Get.find();

  final currentShow = Rxn<ShowModel>();
  final isActive = false.obs;
  final isPolling = false.obs;
  final hasLoaded = false.obs;
  bool get wasStoppedManually => _isManualStop;
  bool _isManualStop = false;

  String _stationId = '';
  Timer? _pollTimer;
  StreamSubscription? _showStartedSub;
  StreamSubscription? _showEndedSub;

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
        _fetchActiveShow();
      }
    });

    _showEndedSub = SocketService.onShowEnded.listen((data) {
      if (data['stationId'] == _stationId) {
        debugPrint('ShowService: Show ended via socket');
        _fetchActiveShow();
      }
    });

    // Initial fetch
    _fetchActiveShow();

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
    isPolling.value = false;
    hasLoaded.value = false;
    currentShow.value = null;
    isActive.value = false;
    _isManualStop = false;
  }

  Future<void> _fetchActiveShow() async {
    if (_stationId.isEmpty) return;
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
          isActive.value = true;

          // Notify if transitioned from inactive to active
          if (!wasActive) {
            debugPrint('ShowService: Show is now active: ${show.name}');
          }
        } else {
          final wasActive = isActive.value;
          currentShow.value = null;
          isActive.value = false;

          // Notify if transitioned from active to inactive
          if (wasActive) {
            debugPrint('ShowService: Show ended, no active show');
          }
        }
        hasLoaded.value = true;
      }
    } catch (e) {
      debugPrint('ShowService: Error fetching active show: $e');
      hasLoaded.value = true;
    }
  }

  String? get showName => currentShow.value?.name;
  int get timeRemaining => currentShow.value?.timeRemainingMinutes ?? 0;
}
