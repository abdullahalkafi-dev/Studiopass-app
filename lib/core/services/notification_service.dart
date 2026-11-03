import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/services/deep_link_router.dart';
import 'package:studiopass/core/services/shared_prefs.dart';
import 'package:studiopass/core/services/socket_service.dart';

class NotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  static StreamSubscription<RemoteMessage>? _foregroundSub;
  static StreamSubscription<RemoteMessage>? _bgTapSub;
  static StreamSubscription<Map<String, dynamic>>? _socketSub;
  static bool _initialized = false;

  static const _defaultChannelId = 'studiopass_default';
  static const _defaultChannelName = 'StudioPass Notifications';

  /// Callback for incoming call notifications (set by CallController)
  static void Function(Map<String, dynamic> data)? onIncomingCallNotification;

  /// Callback for navigation (set from main context)
  static Future<void> Function(String route)? onNavigate;

  /// Callback for in-app notification toast (set from main context)
  static void Function(String title, String body)? onNotificationToast;

  /// Initialize FCM: request permission, get token, set up listeners
  static Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    // Create Android notification channel (required for Android 8+)
    await _createNotificationChannel();

    // Request permission (iOS shows dialog, Android auto-grants)
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // iOS "provisional" delivers quietly and is a granted state too
    final pushAllowed = settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;

    if (pushAllowed) {
      debugPrint('FCM: Permission granted');
      // Get and send FCM token in the background: this runs before the first frame, and on a slow network
      // the round trip to the backend would keep the user on the splash screen (it never throws).
      unawaited(_sendTokenToBackend());

      // Listen for token refresh
      _messaging.onTokenRefresh.listen((newToken) {
        debugPrint('FCM: Token refreshed');
        _sendTokenToBackend(token: newToken);
      });
    } else {
      // Only the PHONE'S push notifications are off. In-app toasts (socket) and opening the right screen from a
      // notification do not depend on that permission, so they are still set up below.
      debugPrint('FCM: Permission denied (push token not registered)');
    }

    // Handle foreground messages
    _foregroundSub?.cancel();
    _foregroundSub = FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Handle notification tap when app is in background
    _bgTapSub?.cancel();
    _bgTapSub = FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

    // Check if app was opened from a notification (cold start)
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      _handleNotificationTap(initialMessage);
    }

    // Listen for socket notifications (in-app toast when foreground)
    _socketSub?.cancel();
    _socketSub = SocketService.onNotification.listen(_handleSocketNotification);
  }

  /// Create Android notification channel (required for Android 8+ / API 26+)
  static Future<void> _createNotificationChannel() async {
    try {
      final androidPlugin = _localNotifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            _defaultChannelId,
            _defaultChannelName,
            description: 'Notifications from StudioPass',
            importance: Importance.high,
            playSound: true,
          ),
        );
        debugPrint('Notification channel created: $_defaultChannelId');
      }
    } catch (e) {
      debugPrint('Failed to create notification channel: $e');
    }
  }

  /// Get current FCM token and send to backend
  static Future<void> _sendTokenToBackend({String? token}) async {
    try {
      // Only send if user is logged in
      if (!SharedPrefs.isLoggedIn()) return;

      final fcmToken = token ?? await _messaging.getToken();
      if (fcmToken == null) return;

      debugPrint('FCM: Sending token to backend');
      final response = await ApiService.patch(
        ApiEndpoints.userFcmToken,
        {'fcmToken': fcmToken},
      );
      final result = ApiService.handleResponse(response);
      if (result['success'] == true) {
        debugPrint('FCM: Token saved successfully');
      }
    } catch (e) {
      debugPrint('FCM: Failed to send token to backend: $e');
    }
  }

  static String? _lastToastKey;
  static DateTime? _lastToastTime;

  /// Deduplicate in-app toast notifications within a 3-second window
  /// (prevents duplicate toasts when both WebSocket and FCM arrive in foreground)
  static void _showToastOnce(String title, String body) {
    if (title.isEmpty && body.isEmpty) return;
    final key = '$title::$body';
    final now = DateTime.now();

    if (_lastToastKey == key &&
        _lastToastTime != null &&
        now.difference(_lastToastTime!).inSeconds < 3) {
      debugPrint('[NotificationService] Suppressing duplicate toast: $key');
      return;
    }

    _lastToastKey = key;
    _lastToastTime = now;
    onNotificationToast?.call(title, body);
  }

  static void _handleForegroundMessage(RemoteMessage message) {
    debugPrint('FCM: Foreground message received: ${message.notification?.title}');
    final data = message.data;

    // Handle incoming call notification in foreground
    if (data['type'] == 'incoming_call') {
      onIncomingCallNotification?.call(data);
    } else if (message.notification != null) {
      // Show in-app toast for other notification types when in foreground (deduplicated)
      _showToastOnce(
        message.notification?.title ?? '',
        message.notification?.body ?? '',
      );
    }
  }

  static void _handleNotificationTap(RemoteMessage message) {
    debugPrint('FCM: Notification tapped: ${message.data}');
    final data = Map<String, dynamic>.from(message.data);

    if (data['type'] == 'incoming_call') {
      onIncomingCallNotification?.call(data);
      return;
    }

    DeepLinkRouter.openFromData(data);
  }

  /// Handle socket notification event — show in-app toast when app is in foreground
  static void _handleSocketNotification(Map<String, dynamic> data) {
    debugPrint('Socket: Notification received: $data');
    final notification = data['notification'];
    if (notification is Map<String, dynamic>) {
      final title = notification['title'] as String? ?? '';
      final body = notification['body'] as String? ?? '';
      _showToastOnce(title, body);
    }
  }

  /// Send current token to backend (call after login)
  /// Deletes old token first to force Firebase to generate a fresh one
  static Future<void> sendTokenAfterLogin() async {
    try {
      // Delete stale token to force a fresh one
      await _messaging.deleteToken();
      debugPrint('FCM: Deleted old token, getting fresh one');
    } catch (e) {
      debugPrint('FCM: Failed to delete old token: $e');
    }
    await _sendTokenToBackend();
  }

  /// Clear FCM token on backend (call on logout)
  static Future<void> clearTokenOnLogout() async {
    try {
      if (!SharedPrefs.isLoggedIn()) return;
      debugPrint('FCM: Clearing token on logout');
      await ApiService.patch(
        ApiEndpoints.userFcmToken,
        {'fcmToken': null},
      );
      debugPrint('FCM: Token cleared successfully');
    } catch (e) {
      debugPrint('FCM: Failed to clear token on logout: $e');
    }
  }

  /// Retry sending FCM token (call after network recovery)
  static Future<void> retryTokenSend() async {
    await _sendTokenToBackend();
  }
}
