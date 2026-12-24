import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/models/station_model.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/shared_prefs.dart';
import '../../home/controllers/home_controller.dart';

class GlobalSearchController extends GetxController {
  final HomeController homeController = Get.find<HomeController>();

  var searchQuery = ''.obs;
  var selectedCategory = 'All'.obs;

  /// Stations found by the server for the current query (beyond what Home has loaded)
  final remoteResults = <StationModel>[].obs;
  final isSearchingRemote = false.obs;
  final searchFailed = false.obs;

  Timer? _debounce;
  int _searchId = 0;

  // Everything known locally first (shown instantly), then what the server found, without duplicates
  List<StationModel> get allStations {
    final seen = <String>{};
    final all = <StationModel>[];
    for (final station in [
      ...homeController.radioList,
      ...homeController.tvList,
      ...homeController.channelsList,
      ...remoteResults,
    ]) {
      if (seen.add(station.id)) all.add(station);
    }
    return all;
  }

  // Filtered results based on query and category
  List<StationModel> get filteredResults {
    String query = searchQuery.value.toLowerCase().trim();

    return allStations.where((item) {
      bool matchesQuery = item.name.toLowerCase().contains(query) ||
                          item.stationCode.toLowerCase().contains(query);

      bool matchesCategory = selectedCategory.value == 'All' ||
                             (selectedCategory.value == 'Radio' && item.category == 'radio') ||
                             (selectedCategory.value == 'TV' && item.category == 'tv') ||
                             (selectedCategory.value == 'Channels' && item.category == 'channel');

      return matchesQuery && matchesCategory;
    }).toList();
  }

  void updateQuery(String query) {
    searchQuery.value = query;

    _debounce?.cancel();
    final text = query.trim();
    if (text.length < 2) {
      // Too short to be worth a request; local filtering is enough
      _searchId++;
      remoteResults.clear();
      isSearchingRemote.value = false;
      searchFailed.value = false;
      return;
    }
    // Wait for a pause in typing, so a fast typist sends one request, not one per letter
    _debounce = Timer(const Duration(milliseconds: 300), () => _searchOnServer(text));
  }

  Future<void> _searchOnServer(String text) async {
    final id = ++_searchId;
    isSearchingRemote.value = true;
    searchFailed.value = false;
    try {
      final params = <String, String>{'search': text, 'limit': '100'};
      final countryId = SharedPrefs.getUserData()?['countryId'];
      if (countryId != null) params['country'] = countryId.toString();
      final query = params.entries
          .map((e) => '${e.key}=${Uri.encodeQueryComponent(e.value)}')
          .join('&');

      final response = await ApiService.get('${ApiEndpoints.stations}?$query');
      final result = ApiService.handleResponse(response);
      // A newer keystroke started another search: this answer is outdated
      if (id != _searchId) return;

      if (result['success'] == true && result['data'] is List) {
        remoteResults.value = (result['data'] as List)
            .map((e) => StationModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      debugPrint('Station search failed: $e');
      if (id == _searchId) searchFailed.value = true;
    } finally {
      if (id == _searchId) isSearchingRemote.value = false;
    }
  }

  /// The heart on a result. A station that only the search found is not in Home's lists, so its card is updated here.
  Future<void> toggleFavourite(StationModel station) async {
    final updated = await homeController.toggleFollow(station.id, known: station);
    if (updated == null) return;
    final i = remoteResults.indexWhere((s) => s.id == station.id);
    if (i != -1) remoteResults[i] = updated;
  }

  void updateCategory(String category) {
    selectedCategory.value = category;
  }

  @override
  void onClose() {
    _debounce?.cancel();
    super.onClose();
  }
}
