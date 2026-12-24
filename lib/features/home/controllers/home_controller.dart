import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/services/app_resync.dart';
import 'package:studiopass/core/services/shared_prefs.dart';
import 'package:studiopass/core/models/station_model.dart';
import 'package:studiopass/core/widgets/app_states.dart';
import 'package:studiopass/features/chat/controllers/chat_controller.dart';

class HomeController extends GetxController {
  var selectedCategoryIndex = 0.obs;
  late final PageController pageController;

  // Station Data
  var radioList = <StationModel>[].obs;
  var isLoadingRadios = false.obs;

  var tvList = <StationModel>[].obs;
  var isLoadingTVs = false.obs;

  var channelsList = <StationModel>[].obs;
  var isLoadingChannels = false.obs;

  /// One state + error per category (a failed load must not look like "no stations")
  final radioState = LoadState.initial.obs;
  final tvState = LoadState.initial.obs;
  final channelState = LoadState.initial.obs;
  final radioError = Rxn<String>();
  final tvError = Rxn<String>();
  final channelError = Rxn<String>();

  String? _countryId;

  /// Stations whose follow request is still running: a second tap is ignored until the first one answered
  final Set<String> _followInFlight = <String>{};
  StreamSubscription? _resyncSub;

  /// The API caps a page at 100; asking for all of them stops stations 21+ from silently disappearing
  static const int _stationLimit = 100;

  @override
  void onInit() {
    super.onInit();
    pageController = PageController(initialPage: selectedCategoryIndex.value);
    _countryId = SharedPrefs.getUserData()?['countryId'];
    // Offline-first: paint last-known lists immediately
    _hydrateFromDisk('radio', radioList);
    _hydrateFromDisk('tv', tvList);
    _hydrateFromDisk('channel', channelsList);
    fetchRadios(); // Load default tab data (refreshes cache)

    // Network or socket came back / app resumed: refresh the lists that are already on screen
    _resyncSub = AppResync.stream.listen((_) {
      fetchRadios();
      if (tvList.isNotEmpty) fetchTVs();
      if (channelsList.isNotEmpty) fetchChannels();
    });
  }

  void _hydrateFromDisk(String category, RxList<StationModel> target) {
    // Old saved data beats an empty screen when the phone is offline; the fresh fetch replaces it at once
    final cached = SharedPrefs.getStationListCache(category, maxAge: const Duration(days: 7));
    if (cached != null && target.isEmpty) {
      try {
        target.value = cached
            .map((e) => StationModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      } catch (_) {}
    }
  }

  @override
  void onClose() {
    _resyncSub?.cancel();
    pageController.dispose();
    super.onClose();
  }

  void changeCategoryIndex(int index) {
    selectedCategoryIndex.value = index;
    if (pageController.hasClients && pageController.page?.round() != index) {
      pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
    _fetchCategoryDataIfNeeded(index);
  }

  void onCategoryPageChanged(int index) {
    selectedCategoryIndex.value = index;
    _fetchCategoryDataIfNeeded(index);
  }

  void _fetchCategoryDataIfNeeded(int index) {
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

  /// Retry for the Favourites tab: load all three categories again, even those that failed.
  Future<void> fetchAllRetry() async {
    await Future.wait([fetchRadios(), fetchTVs(), fetchChannels()]);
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

  /// Toggle follow/unfollow for a station. [known] is the station when it may not be in Home's lists (search results).
  /// Returns the station as the server confirmed it, or null when nothing changed.
  Future<StationModel?> toggleFollow(String stationId, {StationModel? known}) async {
    // Find the station in any list and update optimistically
    StationModel? station;
    for (final list in [radioList, tvList, channelsList]) {
      final idx = list.indexWhere((s) => s.id == stationId);
      if (idx != -1) {
        station = list[idx];
        break;
      }
    }
    station ??= known;
    if (station == null) return null;

    // Already running for this station: two quick taps would send two toggles and end in a random state
    if (!_followInFlight.add(stationId)) return null;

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
        // The chat list's Favourites tab shows followed stations: keep it in step
        if (data['following'] is bool && Get.isRegistered<ChatController>()) {
          Get.find<ChatController>().setFollowed(stationId, data['following'] as bool);
        }
        return confirmedStation;
      }
    } catch (e) {
      debugPrint("Error toggling follow: $e");
      // Revert on error
      _updateStationInLists(stationId, station);
    } finally {
      _followInFlight.remove(stationId);
    }
    return null;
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

  Future<void> fetchRadios() => _fetchCategory(
        category: 'radio',
        list: radioList,
        loadingFlag: isLoadingRadios,
        state: radioState,
        error: radioError,
      );

  Future<void> fetchTVs() => _fetchCategory(
        category: 'tv',
        list: tvList,
        loadingFlag: isLoadingTVs,
        state: tvState,
        error: tvError,
      );

  Future<void> fetchChannels() => _fetchCategory(
        category: 'channel',
        list: channelsList,
        loadingFlag: isLoadingChannels,
        state: channelState,
        error: channelError,
      );

  Future<void> _fetchCategory({
    required String category,
    required RxList<StationModel> list,
    required RxBool loadingFlag,
    required Rx<LoadState> state,
    required Rxn<String> error,
  }) async {
    loadingFlag.value = list.isEmpty;
    state.value = list.isEmpty ? LoadState.loading : LoadState.refreshing;
    error.value = null;
    try {
      final params = <String, String>{'category': category, 'limit': '$_stationLimit'};
      if (_countryId != null) params['country'] = _countryId!;
      final query = params.entries.map((e) => '${e.key}=${e.value}').join('&');
      final response = await ApiService.get('${ApiEndpoints.stations}?$query');
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        final List data = result['data'];
        list.value = data.map((e) => StationModel.fromJson(e)).toList();
        unawaited(SharedPrefs.saveStationListCache(category, data));
      }
      state.value = list.isEmpty ? LoadState.empty : LoadState.loaded;
    } catch (e) {
      debugPrint("Error fetching $category stations: $e");
      error.value = ApiService.friendlyError(e);
      // With saved stations on screen this only shows a small "couldn't refresh" strip
      state.value = LoadState.error;
    } finally {
      loadingFlag.value = false;
    }
  }
}
