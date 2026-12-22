import 'package:get/get.dart';
import 'package:studiopass/core/models/status_model.dart';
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

  /// The station's statuses, or null when it has none. Read inside Obx to follow changes.
  static StationWithStatuses? find(String stationId) {
    final c = _controller;
    if (c == null) return null;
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
    Get.to(
      () => const StatusViewerScreen(),
      transition: Transition.fadeIn,
      duration: const Duration(milliseconds: 200),
    );
    return true;
  }
}
