import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/widgets/custom_progress_dialog.dart';
import 'package:studiopass/features/call/controllers/call_controller.dart';
import 'package:studiopass/features/chat/controllers/chat_controller.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';

/// VA1 (D6): Calls tabs are All / Connected / No answer. The order matches the tab pages.
enum CallFilter {
  all,
  connected,
  missed,
}

class CallHistoryController extends GetxController {
  static CallHistoryController get to => Get.find<CallHistoryController>();

  final calls = <Map<String, dynamic>>[].obs;
  final isLoading = true.obs;
  final isFetchingMore = false.obs;
  final errorMessage = ''.obs;
  final selectedFilter = CallFilter.all.obs;
  late final PageController pageController;

  int _page = 1;
  final hasMore = true.obs;

  @override
  void onInit() {
    super.onInit();
    pageController = PageController(
      initialPage: selectedFilter.value == CallFilter.all ? 0 : 1,
    );
    // Do not fetch here — IndexedStack builds this tab on main open.
    // MainController.changeTabIndex(3) / ensureLoaded() loads on first open.
  }

  bool _hasLoadedOnce = false;

  /// Load history when the Calls tab is first shown (or forced refresh).
  void ensureLoaded({bool refresh = false}) {
    if (!refresh && _hasLoadedOnce && calls.isNotEmpty) return;
    _hasLoadedOnce = true;
    fetchCalls(refresh: true);
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }

  // ─── Filtered Calls ───────────────────────────────────────────────────────

  static bool _isConnected(Map<String, dynamic> c) {
    final status = (c['status'] ?? '').toString().toLowerCase();
    return status == 'answered' || status == 'completed';
  }

  List<Map<String, dynamic>> getCallsForFilter(CallFilter filter) {
    if (filter == CallFilter.connected) {
      return calls.where(_isConnected).toList();
    }
    if (filter == CallFilter.missed) {
      return calls.where((c) {
        final status = (c['status'] ?? '').toString().toLowerCase();
        return status == 'missed' || status == 'rejected' || status == 'cancelled';
      }).toList();
    }
    return calls;
  }

  List<Map<String, dynamic>> get filteredCalls =>
      getCallsForFilter(selectedFilter.value);

  int get connectedCount => calls.where(_isConnected).length;

  int get missedCount {
    return calls.where((c) {
      final status = (c['status'] ?? '').toString().toLowerCase();
      return status == 'missed' || status == 'rejected' || status == 'cancelled';
    }).length;
  }

  void setFilter(CallFilter filter) {
    selectedFilter.value = filter;
    final targetPage = filter.index;
    if (pageController.hasClients && pageController.page?.round() != targetPage) {
      pageController.animateToPage(
        targetPage,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void onPageChanged(int page) {
    selectedFilter.value = CallFilter.values[page.clamp(0, CallFilter.values.length - 1)];
  }

  // ─── Fetch Calls ──────────────────────────────────────────────────────────

  Future<void> fetchCalls({bool refresh = false}) async {
    if (refresh) {
      _page = 1;
      hasMore.value = true;
      isLoading.value = calls.isEmpty;
    }

    if (!hasMore.value || isFetchingMore.value) return;
    isFetchingMore.value = true;
    errorMessage.value = '';

    try {
      final response = await ApiService.get(
        '${ApiEndpoints.callHistory}?page=$_page&limit=25',
      );
      final result = ApiService.handleResponse(response);

      if (result['success'] == true) {
        final data = (result['data'] as List? ?? []).cast<Map<String, dynamic>>();
        final meta = result['meta'];

        if (_page == 1) {
          calls.assignAll(data);
        } else {
          calls.addAll(data);
        }

        if (meta != null && meta['totalPage'] != null) {
          hasMore.value = _page < (meta['totalPage'] as int);
        } else {
          hasMore.value = data.length >= 25;
        }
        _page++;
      } else {
        errorMessage.value = result['message'] ?? 'Failed to load call history';
      }
    } catch (e) {
      debugPrint('[CallHistory] Error fetching calls: $e');
      if (calls.isEmpty) {
        errorMessage.value = 'Failed to load calls. Pull to refresh.';
      }
    } finally {
      isLoading.value = false;
      isFetchingMore.value = false;
    }
  }

  // ─── Date & Time Formatting (User Timezone & AM/PM) ───────────────────────

  String formatCallTime(Map<String, dynamic> call) {
    final startedAt = call['startedAt'] ?? call['createdAt'] ?? '';
    if (startedAt.isEmpty) return '';

    try {
      DateTime dt = DateTime.parse(startedAt);

      // Resolve timezone offset if available from user profile or station
      int? offsetHours;
      try {
        final userProfile = Get.isRegistered<ProfileController>()
            ? Get.find<ProfileController>().userProfile.value
            : null;
        final tz = userProfile?.timezone ?? (call['stationTimezone'] as String?);

        if (tz != null && tz.isNotEmpty) {
          if (tz.contains('Kampala') || tz.contains('Nairobi') || tz == 'EAT') {
            offsetHours = 3;
          } else if (tz.contains('Casablanca') || tz == 'WET' || tz == 'CET') {
            offsetHours = 1;
          } else if (tz.contains('Lagos') || tz == 'WAT') {
            offsetHours = 1;
          } else if (tz.contains('Cairo')) {
            offsetHours = 2;
          }
        }
      } catch (_) {}

      DateTime localTime;
      if (offsetHours != null) {
        final utc = dt.toUtc();
        localTime = utc.add(Duration(hours: offsetHours));
      } else {
        localTime = dt.toLocal();
      }

      final nowInTz = offsetHours != null
          ? DateTime.now().toUtc().add(Duration(hours: offsetHours))
          : DateTime.now();

      final h = localTime.hour;
      final m = localTime.minute.toString().padLeft(2, '0');
      final period = h >= 12 ? 'PM' : 'AM';
      final h12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
      final timeFormatted = '$h12:$m $period';

      final isToday = localTime.year == nowInTz.year &&
          localTime.month == nowInTz.month &&
          localTime.day == nowInTz.day;

      final isYesterday = localTime.year == nowInTz.year &&
          localTime.month == nowInTz.month &&
          localTime.day == nowInTz.day - 1;

      if (isToday) {
        return 'Today, $timeFormatted';
      } else if (isYesterday) {
        return 'Yesterday, $timeFormatted';
      } else {
        final months = [
          'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
          'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
        ];
        final monthStr = months[localTime.month - 1];
        final dayStr = localTime.day.toString().padLeft(2, '0');
        return '$dayStr $monthStr, $timeFormatted';
      }
    } catch (_) {
      return startedAt;
    }
  }

  String formatDuration(dynamic rawSeconds) {
    if (rawSeconds == null) return '';
    final seconds = (rawSeconds as num).toInt();
    if (seconds <= 0) return '';
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // ─── Callback Station (Pre-flight Checks & Trigger) ───────────────────────

  Future<void> recallStation(Map<String, dynamic> call) async {
    final station = call['station'] as Map<String, dynamic>?;
    if (station == null) return;

    final stationId = station['_id'] ?? station['id'] ?? '';
    final stationName = station['name'] ?? 'Station';
    final stationLogo = station['logo'] as String?;
    final category = (station['category'] ?? '').toString().toLowerCase();
    final isActive = station['isActive'] == true;

    if (stationId.isEmpty) return;

    if (category == 'channel') {
      Get.snackbar('Call Not Supported', 'Live voice calls are not available for channels.');
      return;
    }

    // Credit validation check
    int remainingBalance = 0;
    if (Get.isRegistered<ChatController>()) {
      remainingBalance = Get.find<ChatController>().remainingMessages.value;
    }
    if (remainingBalance <= 0) {
      if (Get.isRegistered<ChatController>()) {
        Get.find<ChatController>().showQuotaModal();
      } else {
        Get.snackbar('Studio Credits Required', 'You need Studio Credits to start a voice call.');
      }
      return;
    }

    CustomProgressDialog.show();

    // Verify current active live show from backend
    String activeShowName = 'Live Broadcast';
    try {
      final showRes = await ApiService.get(ApiEndpoints.activeShow(stationId))
          .timeout(const Duration(seconds: 8));
      final showData = ApiService.handleResponse(showRes);
      if (showData['success'] == true && showData['data'] != null) {
        final currentShow = showData['data'];
        activeShowName = currentShow['name'] ?? 'Live Broadcast';
      } else {
        CustomProgressDialog.hide();
        Get.snackbar('Station Offline', 'No active show right now. Try again during live show hours.');
        return;
      }
    } catch (_) {
      // If endpoint fails or show isn't live, proceed to requestCall which performs atomic validation
    }

    final callController = Get.isRegistered<CallController>()
        ? Get.find<CallController>()
        : Get.put(CallController());

    final isQueued = await callController.requestCall(
      stationId: stationId,
      stationDisplayName: stationName,
      activeShowName: activeShowName,
      stationLogoUrl: stationLogo,
      isActive: isActive,
      onRetry: () => recallStation(call),
    );

    CustomProgressDialog.hide();

    if (isQueued) {
      Get.toNamed(AppRoutes.call);
    }
  }
}
