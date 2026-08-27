import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/services/shared_prefs.dart';
import 'package:studiopass/core/models/status_model.dart';
import 'package:studiopass/features/main/controllers/main_controller.dart';

class StatusController extends GetxController {
  var stationStatuses = <StationWithStatuses>[].obs;
  var isLoading = false.obs;
  var selectedStationIndex = 0.obs;
  var selectedStatusIndex = 0.obs;

  String? _countryId;

  @override
  void onInit() {
    super.onInit();
    _countryId = SharedPrefs.getUserData()?['countryId'];

    // Refresh when tab changes to Status (index 2)
    final mainController = Get.find<MainController>();
    ever(mainController.selectedIndex, (int index) {
      if (index == 2) {
        fetchFeed();
      }
    });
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
  }

  void nextStatus() {
    final station = currentStation;
    if (station == null) return;

    if (selectedStatusIndex.value < station.statuses.length - 1) {
      selectedStatusIndex.value++;
    } else if (selectedStationIndex.value < stationStatuses.length - 1) {
      // Move to next station
      selectedStationIndex.value++;
      selectedStatusIndex.value = 0;
    }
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

  Future<void> fetchFeed() async {
    if (_countryId == null) return;

    isLoading.value = true;
    try {
      final response = await ApiService.get(ApiEndpoints.statusFeed(_countryId!));
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        final List data = result['data'];
        stationStatuses.value = data
            .map((e) => StationWithStatuses.fromJson(e))
            .where((s) => s.statuses.isNotEmpty)
            .toList();
      }
    } catch (e) {
      debugPrint("Error fetching status feed: $e");
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> recordView(String statusId) async {
    try {
      await ApiService.post(ApiEndpoints.statusView(statusId), {});
    } catch (e) {
      debugPrint("Error recording view: $e");
    }
  }
}
