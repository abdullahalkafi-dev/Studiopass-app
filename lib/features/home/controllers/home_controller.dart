import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/services/api_service.dart';

class HomeController extends GetxController {
  var selectedCategoryIndex = 0.obs;

  // Channels Data
  var channelsList = <Map<String, dynamic>>[].obs;
  var isLoadingChannels = false.obs;

  // TV Data
  var tvList = <Map<String, dynamic>>[].obs;
  var isLoadingTVs = false.obs;

  // Radio Data
  var radioList = <Map<String, dynamic>>[].obs;
  var isLoadingRadios = false.obs;

  @override
  void onInit() {
    super.onInit();
    fetchRadios(); // Load default tab data
  }

  void changeCategoryIndex(int index) {
    selectedCategoryIndex.value = index;
    if (index == 0 && radioList.isEmpty) {
      fetchRadios();
    } else if (index == 1 && tvList.isEmpty) {
      fetchTVs();
    } else if (index == 2 && channelsList.isEmpty) {
      fetchChannels();
    }
  }

  Future<void> fetchRadios() async {
    isLoadingRadios.value = true;
    try {
      final response = await ApiService.get(
        '${ApiEndpoints.broadcasts}?type=radios',
      );
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        final List data = result['data'];
        radioList.value = data.map((e) => e as Map<String, dynamic>).toList();
      }
    } catch (e) {
      debugPrint("Error fetching radios: $e");
    } finally {
      isLoadingRadios.value = false;
    }
  }

  Future<void> fetchTVs() async {
    isLoadingTVs.value = true;
    try {
      final response = await ApiService.get(
        '${ApiEndpoints.broadcasts}?type=tv',
      );
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        final List data = result['data'];
        tvList.value = data.map((e) => e as Map<String, dynamic>).toList();
      }
    } catch (e) {
      debugPrint("Error fetching TVs: $e");
    } finally {
      isLoadingTVs.value = false;
    }
  }

  Future<void> fetchChannels() async {
    isLoadingChannels.value = true;
    try {
      final response = await ApiService.get(
        '${ApiEndpoints.broadcasts}?type=channel',
      );
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        final List data = result['data'];
        channelsList.value = data
            .map((e) => e as Map<String, dynamic>)
            .toList();
      }
    } catch (e) {
      debugPrint("Error fetching channels: $e");
    } finally {
      isLoadingChannels.value = false;
    }
  }
}
