import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/models/status_model.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/features/status/controllers/status_controller.dart';
import 'package:studiopass/features/status/screens/status_viewer_screen.dart';

/// VA1 (D5): lets a station row know whether the station has an active status, and open it.
/// Reads the Status tab's existing feed; it adds no new request type.
class StationStatusLink {
  StationStatusLink._();

  static StatusController? get _controller =>
      Get.isRegistered<StatusController>() ? Get.find<StatusController>() : null;

  /// Load the status feed once, so Home can show rings before the Status tab is opened.
  static void warmUp() {
    final c = _controller;
    if (c == null) return;
    if (c.stationStatuses.isEmpty && !c.isLoading.value) c.fetchFeed();
  }

  /// The station's statuses, or null when it has none or the listener muted them. Read inside Obx to follow changes.
  static StationWithStatuses? find(String stationId) {
    final c = _controller;
    if (c == null || c.isStationMuted(stationId)) return null;
    for (final s in c.stationStatuses) {
      if (s.station.id == stationId && s.statuses.isNotEmpty) return s;
    }
    return null;
  }

  /// Opens the station's status viewer. Returns false when the station has no status.
  static bool open(String stationId) {
    final c = _controller;
    if (c == null) return false;
    final index = c.stationStatuses.indexWhere((s) => s.station.id == stationId && s.statuses.isNotEmpty);
    if (index == -1) return false;
    c.selectStation(index);
    _showViewer();
    return true;
  }

  static Future<void> _showViewer() async {
    await Get.to(
      () => const StatusViewerScreen(),
      transition: Transition.fadeIn,
      duration: const Duration(milliseconds: 200),
    );
  }

  static bool _opening = false;

  /// Opens the status a chat message replied to. Completes when the viewer is closed.
  static Future<void> openStatus(String stationId, String statusId, {bool stationActive = false}) async {
    final c = _controller;
    if (c == null || _opening) return;
    final index = c.stationStatuses.indexWhere((s) => s.station.id == stationId);
    if (index != -1) {
      final statusIndex = c.stationStatuses[index].statuses.indexWhere((s) => s.id == statusId);
      if (statusIndex != -1 && c.stationStatuses[index].statuses[statusIndex].isActive) {
        c.selectStation(index, statusIndex: statusIndex);
        return _showViewer();
      }
    }

    // Not in the loaded feed: the station is muted, or the feed is older than the status
    _opening = true;
    StatusModel? status;
    StationInfo? station;
    try {
      final data = ApiService.handleResponse(await ApiService.get(ApiEndpoints.statusById(statusId)))['data'];
      final json = Map<String, dynamic>.from(data as Map);
      status = StatusModel.fromJson(json);
      final info = json['station'];
      station = StationInfo(
        id: stationId,
        name: info is Map ? (info['name'] ?? '').toString() : '',
        logo: info is Map ? info['logo']?.toString() : null,
        isActive: stationActive,
      );
    } catch (e) {
      debugPrint('Could not open status $statusId: $e');
      if (!(e is ApiException && e.statusCode == 404)) {
        Get.snackbar('Status', ApiService.friendlyError(e));
        return;
      }
    } finally {
      _opening = false;
    }
    if (status == null || station == null || !status.isActive) {
      Get.snackbar('Status', 'This status is no longer available.');
      return;
    }
    c.selectSingle(StationWithStatuses(station: station, statuses: [status]));
    return _showViewer();
  }
}
