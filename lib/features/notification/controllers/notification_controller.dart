import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/app_resync.dart';
import '../../../core/services/shared_prefs.dart';
import '../../../core/services/socket_service.dart';
import '../models/notification_model.dart';

class NotificationController extends GetxController {
  final RxList<NotificationModel> notifications = <NotificationModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isRefreshing = false.obs;
  final RxInt unreadCount = 0.obs;

  /// Set when the list could not be loaded and there is nothing to show (null otherwise)
  final Rxn<String> loadError = Rxn<String>();
  final RxBool isLoadingMore = false.obs;
  final RxBool hasMore = true.obs;

  static const int _pageSize = 20;
  int _page = 1;

  StreamSubscription? _socketSubscription;
  StreamSubscription? _resyncSub;
  bool _listLoadedOnce = false;

  @override
  void onInit() {
    super.onInit();
    if (SharedPrefs.isLoggedIn()) {
      // Home only needs the badge — full list loads when Notifications opens
      fetchUnreadCount();
      _listenToSocketNotifications();
      // Back from offline / background: the badge and (if already opened once) the list may be stale
      _resyncSub = AppResync.stream.listen((_) {
        fetchUnreadCount();
        if (_listLoadedOnce) fetchNotifications(isRefresh: true);
      });
    }
  }

  /// Load the full list on first open of the Notifications screen.
  void ensureListLoaded({bool force = false}) {
    if (!SharedPrefs.isLoggedIn()) return;
    if (!force && _listLoadedOnce && notifications.isNotEmpty) return;
    _listLoadedOnce = true;
    fetchNotifications(isRefresh: force);
  }

  @override
  void onClose() {
    _socketSubscription?.cancel();
    _resyncSub?.cancel();
    super.onClose();
  }

  /// Listen for real-time notification socket events
  void _listenToSocketNotifications() {
    try {
      _socketSubscription?.cancel();
      _socketSubscription = SocketService.onNotification.listen((data) {
        debugPrint('[NotificationController] Real-time notification received: $data');
        if (data.containsKey('notification')) {
          final notifData = data['notification'];
          if (notifData is Map<String, dynamic>) {
            _addLive(NotificationModel.fromJson(notifData));
          }
        } else {
          _addLive(NotificationModel.fromJson(data));
        }
      });
    } catch (e) {
      debugPrint('[NotificationController] Socket listen error: $e');
    }
  }

  /// A live notification may also arrive through a list reload: add it once.
  void _addLive(NotificationModel notification) {
    if (notification.id.isNotEmpty && notifications.any((n) => n.id == notification.id)) return;
    notifications.insert(0, notification);
    unreadCount.value++;
  }

  /// Fetch unread notification count
  Future<void> fetchUnreadCount() async {
    if (!SharedPrefs.isLoggedIn()) {
      unreadCount.value = 0;
      return;
    }

    try {
      final response = await ApiService.get(ApiEndpoints.notificationUnreadCount);
      if (response.statusCode == 200) {
        final result = ApiService.handleResponse(response);
        if (result['success'] == true && result['data'] != null) {
          final data = result['data'];
          final count = data is Map ? (data['count'] ?? 0) : data;
          unreadCount.value = count is int ? count : int.tryParse(count.toString()) ?? 0;
        }
      }
    } catch (e) {
      debugPrint('[NotificationController] Error fetching unread count: $e');
    }
  }

  /// Fetch all notifications
  Future<void> fetchNotifications({bool isRefresh = false}) async {
    if (!SharedPrefs.isLoggedIn()) {
      isLoading.value = false;
      isRefreshing.value = false;
      notifications.clear();
      return;
    }

    if (isRefresh) {
      isRefreshing.value = true;
    } else {
      isLoading.value = true;
    }
    loadError.value = null;

    try {
      final response = await ApiService.get('${ApiEndpoints.notifications}?page=1&limit=$_pageSize');
      if (response.statusCode == 200) {
        final result = ApiService.handleResponse(response);

        if (result['success'] == true && result['data'] != null) {
          final rawData = result['data'];
          List list = [];
          if (rawData is List) {
            list = rawData;
          } else if (rawData is Map && rawData['notifications'] is List) {
            list = rawData['notifications'];
          }
          final parsed = list
              .whereType<Map>()
              .map((item) => NotificationModel.fromJson(Map<String, dynamic>.from(item)))
              .toList();
          notifications.assignAll(parsed);
          _page = 1;
          hasMore.value = parsed.length >= _pageSize;
        }
      }
    } catch (e) {
      debugPrint('[NotificationController] Error fetching notifications: $e');
      // Keep what is already on screen; only an empty screen needs an error with a retry
      if (notifications.isEmpty) loadError.value = ApiService.friendlyError(e);
    } finally {
      isLoading.value = false;
      isRefreshing.value = false;
    }
  }

  /// Next page of older notifications (called when the end of the list is reached).
  Future<void> loadMore() async {
    if (isLoadingMore.value || isLoading.value || isRefreshing.value || !hasMore.value) return;
    if (!SharedPrefs.isLoggedIn()) return;

    isLoadingMore.value = true;
    try {
      final next = _page + 1;
      final response = await ApiService.get('${ApiEndpoints.notifications}?page=$next&limit=$_pageSize');
      if (response.statusCode == 200) {
        final result = ApiService.handleResponse(response);
        final rawData = result['data'];
        List list = [];
        if (rawData is List) {
          list = rawData;
        } else if (rawData is Map && rawData['notifications'] is List) {
          list = rawData['notifications'];
        }
        final known = notifications.map((n) => n.id).toSet();
        final parsed = list
            .whereType<Map>()
            .map((item) => NotificationModel.fromJson(Map<String, dynamic>.from(item)))
            .where((n) => !known.contains(n.id))
            .toList();
        notifications.addAll(parsed);
        _page = next;
        hasMore.value = list.length >= _pageSize;
      }
    } catch (e) {
      debugPrint('[NotificationController] Error loading more notifications: $e');
    } finally {
      isLoadingMore.value = false;
    }
  }

  /// Mark a single notification as read
  Future<void> markAsRead(String id) async {
    final index = notifications.indexWhere((item) => item.id == id);
    if (index != -1 && !notifications[index].isRead) {
      // Optimistic UI update
      notifications[index] = notifications[index].copyWith(isRead: true);
      if (unreadCount.value > 0) unreadCount.value--;

      try {
        await ApiService.patch(ApiEndpoints.notificationMarkRead(id), {});
      } catch (e) {
        debugPrint('[NotificationController] Error marking notification as read: $e');
        // The server did not hear about it: show it as unread again instead of lying
        final again = notifications.indexWhere((item) => item.id == id);
        if (again != -1) notifications[again] = notifications[again].copyWith(isRead: false);
        unreadCount.value++;
      }
    }
  }

  /// Mark all notifications as read
  Future<void> markAllAsRead() async {
    if (notifications.isEmpty) return;

    // Optimistic UI update
    final updatedList = notifications.map((n) => n.copyWith(isRead: true)).toList();
    notifications.assignAll(updatedList);
    unreadCount.value = 0;

    try {
      await ApiService.patch(ApiEndpoints.notificationMarkAllRead, {});
    } catch (e) {
      debugPrint('[NotificationController] Error marking all notifications as read: $e');
      fetchUnreadCount();
      fetchNotifications();
    }
  }
}
