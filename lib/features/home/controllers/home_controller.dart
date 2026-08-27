import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/services/shared_prefs.dart';
import 'package:studiopass/core/models/station_model.dart';

class HomeController extends GetxController {
  var selectedCategoryIndex = 0.obs;

  // Station Data
  var radioList = <StationModel>[].obs;
  var isLoadingRadios = false.obs;

  var tvList = <StationModel>[].obs;
  var isLoadingTVs = false.obs;

  var channelsList = <StationModel>[].obs;
  var isLoadingChannels = false.obs;

  String? _countryId;

  @override
  void onInit() {
    super.onInit();
    _countryId = SharedPrefs.getUserData()?['countryId'];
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
    } else if (index == 3) {
      fetchAllForFollowed();
    }
  }

  Future<void> fetchAllForFollowed() async {
    final futures = <Future>[];
    if (radioList.isEmpty) futures.add(fetchRadios());
    if (tvList.isEmpty) futures.add(fetchTVs());
    if (channelsList.isEmpty) futures.add(fetchChannels());
    if (futures.isNotEmpty) {
      await Future.wait(futures);
    }
  }

  /// Toggle follow/unfollow for a station
  Future<void> toggleFollow(String stationId) async {
    // Find the station in any list and update optimistically
    StationModel? station;
    for (final list in [radioList, tvList, channelsList]) {
      final idx = list.indexWhere((s) => s.id == stationId);
      if (idx != -1) {
        station = list[idx];
        break;
      }
    }
    if (station == null) return;

    final wasFollowing = station.isFollowing;
    final oldCount = station.followersCount;

    // Optimistic update
    final updatedStation = station.copyWith(
      isFollowing: !wasFollowing,
      followersCount: wasFollowing ? oldCount - 1 : oldCount + 1,
    );

    _updateStationInLists(stationId, updatedStation);

    try {
      final response = await ApiService.post(
        ApiEndpoints.followStation(stationId),
        {},
      );
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        final data = result['data'];
        // Apply server-confirmed state
        final confirmedStation = station.copyWith(
          isFollowing: data['following'],
          followersCount: data['followersCount'],
        );
        _updateStationInLists(stationId, confirmedStation);
      }
    } catch (e) {
      debugPrint("Error toggling follow: $e");
      // Revert on error
      _updateStationInLists(stationId, station);
    }
  }

  void _updateStationInLists(String stationId, StationModel updated) {
    for (final list in [radioList, tvList, channelsList]) {
      final idx = list.indexWhere((s) => s.id == stationId);
      if (idx != -1) {
        list[idx] = updated;
        break;
      }
    }
  }

  /// Get list of followed stations for current category
  List<StationModel> get followedStations {
    final currentList = _getCurrentList();
    return currentList.where((s) => s.isFollowing).toList();
  }

  /// Get list of all followed stations across all categories (Radios, TVs, Channels)
  List<StationModel> get allFollowedStations {
    final seen = <String>{};
    final list = <StationModel>[];
    for (final l in [radioList, tvList, channelsList]) {
      for (final s in l) {
        if (s.isFollowing && !seen.contains(s.id)) {
          seen.add(s.id);
          list.add(s);
        }
      }
    }
    return list;
  }

  List<StationModel> _getCurrentList() {
    switch (selectedCategoryIndex.value) {
      case 0:
        return radioList;
      case 1:
        return tvList;
      case 2:
        return channelsList;
      default:
        return radioList;
    }
  }

  Future<void> fetchRadios() async {
    isLoadingRadios.value = true;
    try {
      final params = <String, String>{'category': 'radio'};
      if (_countryId != null) params['country'] = _countryId!;
      final query = params.entries.map((e) => '${e.key}=${e.value}').join('&');
      final response = await ApiService.get('${ApiEndpoints.stations}?$query');
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        final List data = result['data'];
        radioList.value = data.map((e) => StationModel.fromJson(e)).toList();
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
      final params = <String, String>{'category': 'tv'};
      if (_countryId != null) params['country'] = _countryId!;
      final query = params.entries.map((e) => '${e.key}=${e.value}').join('&');
      final response = await ApiService.get('${ApiEndpoints.stations}?$query');
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        final List data = result['data'];
        tvList.value = data.map((e) => StationModel.fromJson(e)).toList();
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
      final params = <String, String>{'category': 'channel'};
      if (_countryId != null) params['country'] = _countryId!;
      final query = params.entries.map((e) => '${e.key}=${e.value}').join('&');
      final response = await ApiService.get('${ApiEndpoints.stations}?$query');
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        final List data = result['data'];
        channelsList.value = data.map((e) => StationModel.fromJson(e)).toList();
      }
    } catch (e) {
      debugPrint("Error fetching channels: $e");
    } finally {
      isLoadingChannels.value = false;
    }
  }
}
