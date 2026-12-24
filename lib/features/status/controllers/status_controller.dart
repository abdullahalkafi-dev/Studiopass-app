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

  /// Stations whose updates the listener muted (their chat is not affected)
  final mutedStations = <MutedStation>[].obs;
  final showMutedStations = false.obs;
  final _muteInFlight = <String>{};
  bool _mutesLoaded = false;

  /// One status opened from outside the feed (a reply in the chat): the viewer plays only this
  final _single = Rxn<StationWithStatuses>();

  /// While the viewer is open the feed must not be reordered under it: the story, and a reply being
  /// typed to it, would jump to another station.
  int _openViewers = 0;
  bool _refreshAfterViewer = false;

  final _replyInfo = <String, StatusReplyInfo>{};
  final _replyInfoAt = <String, DateTime>{};
  static const Duration _replyInfoTtl = Duration(seconds: 60);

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

  /// What the viewer plays: the feed, or a single status opened from the chat.
  List<StationWithStatuses> get _playing {
    final single = _single.value;
    return single != null ? [single] : stationStatuses;
  }

  bool isStationMuted(String stationId) => mutedStations.any((m) => m.station.id == stationId);

  bool get hasVisibleStations => stationStatuses.any((s) => !isStationMuted(s.station.id));

  void onViewerOpened() => _openViewers++;

  void onViewerClosed() {
    if (_openViewers > 0) _openViewers--;
    if (_openViewers > 0) return;
    _single.value = null;
    if (_refreshAfterViewer) {
      _refreshAfterViewer = false;
      fetchFeed();
    }
  }

  StationWithStatuses? get currentStation {
    final playing = _playing;
    if (selectedStationIndex.value < playing.length) {
      return playing[selectedStationIndex.value];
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

  int get totalStatusesForCurrentStation {
    return currentStation?.statuses.length ?? 0;
  }

  void selectStation(int index, {int statusIndex = 0}) {
    _single.value = null;
    selectedStationIndex.value = index;
    selectedStatusIndex.value = statusIndex;
    markCurrentStatusViewed();
  }

  /// Play one status on its own.
  void selectSingle(StationWithStatuses station) {
    _single.value = station;
    selectedStationIndex.value = 0;
    selectedStatusIndex.value = 0;
    markCurrentStatusViewed();
  }

  /// The next station to play in that direction, passing over muted ones. -1 when there is none.
  int _neighbour(int step) {
    final playing = _playing;
    for (var i = selectedStationIndex.value + step; i >= 0 && i < playing.length; i += step) {
      if (!isStationMuted(playing[i].station.id)) return i;
    }
    return -1;
  }

  bool nextStatus() {
    final station = currentStation;
    if (station == null) return false;

    if (selectedStatusIndex.value < station.statuses.length - 1) {
      selectedStatusIndex.value++;
      return true;
    }
    final next = _neighbour(1);
    if (next != -1) {
      selectedStationIndex.value = next;
      selectedStatusIndex.value = 0;
      return true;
    }
    // Reached the end of all statuses
    return false;
  }

  void previousStatus() {
    if (selectedStatusIndex.value > 0) {
      selectedStatusIndex.value--;
      return;
    }
    final previous = _neighbour(-1);
    if (previous != -1) {
      // The previous station's last status
      selectedStationIndex.value = previous;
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

  Future<void> fetchFeed({bool withMutes = false}) async {
    if (withMutes || !_mutesLoaded) unawaited(fetchMutes());
    if (_openViewers > 0 && stationStatuses.isNotEmpty) {
      _refreshAfterViewer = true;
      return;
    }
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

  // ─── Muted updates ────────────────────────────────────────────────────────

  Future<void> fetchMutes() async {
    try {
      final result = ApiService.handleResponse(await ApiService.get(ApiEndpoints.statusMutes));
      final data = result['data'];
      if (data is! List) return;
      _mutesLoaded = true;
      // A mute or unmute sent meanwhile is newer than this answer
      if (_muteInFlight.isNotEmpty) return;
      mutedStations.value = data
          .whereType<Map>()
          .map((m) => MutedStation.fromJson(Map<String, dynamic>.from(m)))
          .where((m) => m.station.id.isNotEmpty)
          .toList();
    } catch (e) {
      // The feed already leaves muted stations out; only the "Muted updates" row is missing until the next try
      debugPrint('Error loading muted stations: $e');
    }
  }

  /// Mute or unmute a station's updates. Returns null when done, otherwise what to tell the listener.
  Future<String?> setStationMuted(StationInfo station, bool muted) async {
    if (!_muteInFlight.add(station.id)) return 'Please wait a moment.';
    _applyMute(station, muted);
    try {
      final endpoint = ApiEndpoints.statusMute(station.id);
      ApiService.handleResponse(
        muted ? await ApiService.put(endpoint, {}) : await ApiService.delete(endpoint),
      );
    } catch (e) {
      debugPrint('Error changing mute: $e');
      _applyMute(station, !muted);
      return ApiService.friendlyError(e);
    } finally {
      _muteInFlight.remove(station.id);
    }
    // The server left this station out of the feed while it was muted
    if (!muted) unawaited(fetchFeed());
    return null;
  }

  void _applyMute(StationInfo station, bool muted) {
    mutedStations.removeWhere((m) => m.station.id == station.id);
    if (muted) mutedStations.insert(0, MutedStation(station));
  }

  // ─── Report ───────────────────────────────────────────────────────────────

  /// Returns null when the report was sent, otherwise what to tell the listener.
  Future<String?> reportStatus(String statusId, String reason, String note) async {
    try {
      ApiService.handleResponse(await ApiService.post(ApiEndpoints.statusReport(statusId), {
        'reason': reason,
        if (note.trim().isNotEmpty) 'note': note.trim(),
      }));
      return null;
    } catch (e) {
      debugPrint('Error reporting status: $e');
      return ApiService.friendlyError(e);
    }
  }

  // ─── Reply ────────────────────────────────────────────────────────────────

  /// Where a reply would go and what it costs. Null when it could not be checked (no network): the
  /// server then decides when the reply is sent.
  Future<StatusReplyInfo?> loadReplyInfo(String stationId, {bool force = false}) async {
    final at = _replyInfoAt[stationId];
    if (!force && at != null && DateTime.now().difference(at) < _replyInfoTtl) return _replyInfo[stationId];
    try {
      final result = ApiService.handleResponse(await ApiService.get(ApiEndpoints.statusReplyInfo(stationId)));
      final info = StatusReplyInfo.fromJson(Map<String, dynamic>.from(result['data'] as Map));
      _replyInfo[stationId] = info;
      _replyInfoAt[stationId] = DateTime.now();
      return info;
    } on ApiException catch (e) {
      // The server does not offer replies for this station
      if (e.statusCode == 404) return const StatusReplyInfo(canReply: false);
      return null;
    } catch (e) {
      debugPrint('Error loading reply info: $e');
      return null;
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
