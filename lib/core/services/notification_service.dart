import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/services/shared_prefs.dart';

class NotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  /// Initialize FCM: request permission, get token, set up listeners
  static Future<void> initialize() async {
    // Request permission (iOS shows dialog, Android auto-grants)
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      debugPrint('FCM: Permission granted');
    } else {
      debugPrint('FCM: Permission denied');
      return;
    }

    // Get and send FCM token
    await _sendTokenToBackend();

    // Listen for token refresh
    _messaging.onTokenRefresh.listen((newToken) {
      debugPrint('FCM: Token refreshed');
      _sendTokenToBackend(token: newToken);
    });

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Handle notification tap when app is in background
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);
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

  static void _handleForegroundMessage(RemoteMessage message) {
    debugPrint('FCM: Foreground message received: ${message.notification?.title}');
    // Optionally show in-app notification banner here
  }

  static void _handleNotificationTap(RemoteMessage message) {
    debugPrint('FCM: Notification tapped: ${message.data}');
    // Navigate to relevant screen based on message.data
    // e.g., if data['type'] == 'reply', navigate to chat
  }

  /// Send current token to backend (call after login)
  static Future<void> sendTokenAfterLogin() async {
    await _sendTokenToBackend();
  }
}
