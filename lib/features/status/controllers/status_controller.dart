import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/services/app_resync.dart';
import 'package:studiopass/core/widgets/app_states.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/services/shared_prefs.dart';
import 'package:studiopass/core/models/status_model.dart';
import 'package:studiopass/features/main/controllers/main_controller.dart';

class StatusController extends GetxController {
  var stationStatuses = <StationWithStatuses>[].obs;
  var isLoading = false.obs;

  /// Feed state + error for the Status tab (a failed load must not look like "no status updates")
  final feedState = LoadState.initial.obs;
  final feedError = Rxn<String>();
  StreamSubscription? _resyncSub;
  var selectedStationIndex = 0.obs;
  var selectedStatusIndex = 0.obs;
  var isMuted = false.obs;

  final Set<String> _recordedViewsInSession = <String>{};
  String? _countryId;
  DateTime? _lastFeedFetchAt;
  static const Duration _feedTtl = Duration(seconds: 45);

  void toggleMute() {
    isMuted.value = !isMuted.value;
  }

  @override
  void onInit() {
    super.onInit();
    _countryId = SharedPrefs.getUserData()?['countryId'];

    // Refresh when tab changes to Status (index 2) — only if TTL expired
    try {
      final mainController = Get.find<MainController>();
      ever(mainController.selectedIndex, (int index) {
        if (index == 2) {
          final last = _lastFeedFetchAt;
          if (last == null ||
              DateTime.now().difference(last) > _feedTtl ||
              stationStatuses.isEmpty) {
            fetchFeed();
          }
        }
      });
    } catch (_) {}

    // Record view whenever active status or station index changes
    ever(selectedStatusIndex, (_) => markCurrentStatusViewed());
    ever(selectedStationIndex, (_) => markCurrentStatusViewed());

    // Network or socket came back / app resumed: refresh a feed that is already on screen
    _resyncSub = AppResync.stream.listen((_) {
      if (stationStatuses.isNotEmpty) fetchFeed();
    });
  }

  @override
  void onClose() {
    _resyncSub?.cancel();
    super.onClose();
  }

  List<StationWithStatuses> get followedStations => stationStatuses;

  StationWithStatuses? get currentStation {
    if (selectedStationIndex.value < stationStatuses.length) {
      return stationStatuses[selectedStationIndex.value];
    }
    return null;
  }

  StatusModel? get currentStatus {
    final station = currentStation;
    if (station == null) return null;
    if (selectedStatusIndex.value < station.statuses.length) {
      return station.statuses[selectedStatusIndex.value];
    }
    return null;
  }

  int get totalStations => stationStatuses.length;

  int get totalStatusesForCurrentStation {
    return currentStation?.statuses.length ?? 0;
  }

  void selectStation(int index) {
    selectedStationIndex.value = index;
    selectedStatusIndex.value = 0;
    markCurrentStatusViewed();
  }

  bool nextStatus() {
    final station = currentStation;
    if (station == null) return false;

    if (selectedStatusIndex.value < station.statuses.length - 1) {
      selectedStatusIndex.value++;
      return true;
    } else if (selectedStationIndex.value < stationStatuses.length - 1) {
      // Move to next station
      selectedStationIndex.value++;
      selectedStatusIndex.value = 0;
      return true;
    }
    // Reached the end of all statuses
    return false;
  }

  void previousStatus() {
    if (selectedStatusIndex.value > 0) {
      selectedStatusIndex.value--;
    } else if (selectedStationIndex.value > 0) {
      // Move to previous station's last status
      selectedStationIndex.value--;
      final station = currentStation;
      if (station != null) {
        selectedStatusIndex.value = station.statuses.length - 1;
      }
    }
  }

  void markCurrentStatusViewed() {
    final status = currentStatus;
    if (status == null) return;
    if (!_recordedViewsInSession.contains(status.id)) {
      _recordedViewsInSession.add(status.id);
      recordView(status.id);
      status.isViewed = true;
      stationStatuses.refresh();
    }
  }

  Future<void> fetchFeed() async {
    _countryId = SharedPrefs.getUserData()?['countryId'] ?? _countryId;
    if (_countryId == null) {
      debugPrint("fetchFeed skipped: countryId is not available");
      isLoading.value = false;
      if (stationStatuses.isEmpty) {
        feedError.value = 'Your country is not set yet. Complete your profile to see status updates.';
        feedState.value = LoadState.error;
      }
      return;
    }

    isLoading.value = true;
    feedError.value = null;
    feedState.value = stationStatuses.isEmpty ? LoadState.loading : LoadState.refreshing;
    try {
      final response = await ApiService.get(ApiEndpoints.statusFeed(_countryId!));
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        _lastFeedFetchAt = DateTime.now();
        final List data = result['data'];
        final list = data
            .map((e) => StationWithStatuses.fromJson(e))
            .where((s) => s.statuses.isNotEmpty)
            .toList();

        // Sort: unviewed stations first, viewed stations below
        list.sort((a, b) {
          if (a.hasUnviewed && !b.hasUnviewed) return -1;
          if (!a.hasUnviewed && b.hasUnviewed) return 1;
          return 0;
        });

        stationStatuses.value = list;
      }
      feedState.value = stationStatuses.isEmpty ? LoadState.empty : LoadState.loaded;
    } catch (e) {
      debugPrint("Error fetching status feed: $e");
      feedError.value = ApiService.friendlyError(e);
      // With statuses on screen this shows a small "couldn't refresh" strip; without, an error with Retry
      feedState.value = LoadState.error;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> recordView(String statusId) async {
    try {
      await ApiService.post(ApiEndpoints.statusView(statusId), {});
    } catch (e) {
      debugPrint("Error recording view: $e");
      // The server never counted it: forget that it was "recorded" so the next time it is shown it is sent again
      _recordedViewsInSession.remove(statusId);
    }
  }

  Future<void> likeStatus(String statusId) async {
    final status = currentStatus;
    if (status == null || status.id != statusId) return;

    // One-way like: if already liked, no-op (no duplicate API call)
    if (status.isLiked) return;

    // Optimistic UI update
    status.isLiked = true;
    status.likeCount += 1;
    stationStatuses.refresh();

    try {
      final response = await ApiService.post(ApiEndpoints.statusLike(statusId), {});
      final result = ApiService.handleResponse(response);
      if (result['success'] == true && result['data'] != null) {
        status.isLiked = true;
        status.likeCount = result['data']['likeCount'] ?? status.likeCount;
        stationStatuses.refresh();
      }
    } catch (e) {
      debugPrint("Error liking status: $e");
      // Revert on error
      status.isLiked = false;
      status.likeCount = (status.likeCount - 1).clamp(0, 999999);
      stationStatuses.refresh();
    }
  }

  // Alias toggleLike to likeStatus for backwards compatibility
  Future<void> toggleLike(String statusId) => likeStatus(statusId);
}
