import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/services/notification_service.dart';
import 'package:studiopass/core/services/shared_prefs.dart';
import 'package:studiopass/core/services/show_service.dart';
import 'package:studiopass/core/services/socket_service.dart';
import 'package:studiopass/features/call/controllers/call_controller.dart';
import 'package:studiopass/features/call/controllers/call_history_controller.dart';
import 'package:studiopass/features/chat/controllers/chat_controller.dart';
import 'package:studiopass/features/home/controllers/home_controller.dart';
import 'package:studiopass/features/main/controllers/main_controller.dart';
import 'package:studiopass/features/notification/controllers/notification_controller.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';
import 'package:studiopass/features/status/controllers/status_controller.dart';

/// The one way a session ends: user pressed Logout, the server rejected the refresh token, or an
/// administrator ended this device's session.
///
/// Order matters:
///  1. the screen changes at once, so the button never feels dead on a bad network;
///  2. the server is told in the background, with the token that is still valid (never awaited);
///  3. everything that belongs to the user is cleared, so the next person on this phone starts clean.
class SessionManager {
  SessionManager._();

  static bool _running = false;

  /// Session id (`sid`) inside the access token, or null when the token carries none.
  static String? currentSessionId() => ApiService.accessTokenClaim('sid');

  static Future<void> logout({bool notifyServer = true}) async {
    if (_running) return;
    _running = true;
    try {
      // 1. Tell the server first: these calls read the token synchronously, before it is cleared below.
      if (notifyServer && SharedPrefs.isLoggedIn()) {
        unawaited(ApiService.post(ApiEndpoints.logout, {'refreshToken': SharedPrefs.getRefreshToken()})
            .then((_) {}, onError: (Object e) => debugPrint('[Session] server logout failed: $e')));
        unawaited(NotificationService.clearTokenOnLogout());
      }

      // 2. A live call must not outlive the session (the server end-call is started here, with the token)
      if (Get.isRegistered<CallController>()) {
        await Get.find<CallController>().forceReset();
      }

      // 3. Stop live data, forget the user
      SocketService.disconnect();
      if (Get.isRegistered<ShowService>()) ShowService.to.stopTracking();
      await SharedPrefs.clearUserScope();

      // 4. Leave. Screens of the old session are removed with the navigation.
      Get.offAllNamed(AppRoutes.login);

      // 5. Drop the user's controllers once the old screens are gone, so the next login builds fresh ones
      Future.delayed(const Duration(milliseconds: 700), _dropUserControllers);
    } finally {
      _running = false;
    }
  }

  static void _dropUserControllers() {
    void drop<T extends GetxController>() {
      try {
        if (Get.isRegistered<T>()) Get.delete<T>(force: true);
      } catch (e) {
        debugPrint('[Session] could not drop ${T.toString()}: $e');
      }
    }

    drop<MainController>();
    drop<HomeController>();
    drop<ChatController>();
    drop<ProfileController>();
    drop<StatusController>();
    drop<NotificationController>();
    drop<CallHistoryController>();
  }
}
