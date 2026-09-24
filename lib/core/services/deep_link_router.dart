import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/core/services/shared_prefs.dart';
import 'package:studiopass/core/utils/profile_gate.dart';

/// Resolves notification payloads into app routes.
///
/// Backend contract (flat FCM data strings):
/// - route: explicit path e.g. `/chat/:id` or `/support-chat`
/// - kind:  station_reply | support_reply | ...
/// - stationId / conversationId / ticketId as needed
///
/// New notification types only need a mapping here — not scattered ifs.
class DeepLinkRouter {
  DeepLinkRouter._();

  static String? _pendingRoute;
  static Map<String, dynamic>? _pendingArguments;

  static const _authRoutes = {
    AppRoutes.splash,
    AppRoutes.onboarding,
    AppRoutes.login,
    AppRoutes.otp,
    AppRoutes.profileCompletion,
  };

  /// Build a GetX route from notification / socket payload.
  static String? resolveRoute(Map<String, dynamic> data) {
    if (data.isEmpty) return null;

    final kind = data['kind']?.toString();
    final type = data['type']?.toString();
    final conversationId = data['conversationId']?.toString();
    final stationId = data['stationId']?.toString();
    final challengeId = data['challengeId']?.toString();

    if (kind == 'support_reply' ||
        (type == 'reply' && conversationId != null && stationId == null)) {
      if (conversationId != null && conversationId.isNotEmpty) {
        return '${AppRoutes.supportChat}/$conversationId';
      }
      return AppRoutes.supportChat;
    }

    if (kind == 'station_reply' ||
        (type == 'reply' && stationId != null)) {
      if (stationId != null && stationId.isNotEmpty) {
        return '/chat/$stationId';
      }
    }

    if (kind == 'challenge_result' ||
        kind == 'challenge_start' ||
        type == 'challenge_winner' ||
        type == 'challenge_result' ||
        type == 'challenge_start') {
      if (challengeId != null && challengeId.isNotEmpty) {
        return '/challenge-result/$challengeId';
      }
      return AppRoutes.myChallenges;
    }

    final explicit = data['route']?.toString().trim();
    if (explicit != null && explicit.isNotEmpty) {
      return _normalizeRoute(explicit, data);
    }

    return null;
  }

  static String _normalizeRoute(String route, Map<String, dynamic> data) {
    var path = route.startsWith('/') ? route : '/$route';

    if (path.contains(':stationId')) {
      final stationId = data['stationId']?.toString() ?? '';
      path = path.replaceAll(':stationId', stationId);
    }
    if (path.contains(':conversationId')) {
      final conversationId = data['conversationId']?.toString() ?? '';
      path = path.replaceAll(':conversationId', conversationId);
    }
    if (path.contains(':challengeId') || path.contains('/challenge-result/')) {
      final challengeId = data['challengeId']?.toString() ?? '';
      if (path.contains(':challengeId')) {
        path = path.replaceAll(':challengeId', challengeId);
      }
    }
    if (path.contains(':id')) {
      final id = data['challengeId']?.toString() ??
          data['stationId']?.toString() ??
          data['conversationId']?.toString() ??
          '';
      path = path.replaceAll(':id', id);
    }

    // Drop unresolved placeholders
    if (path.contains(':')) return path.split(':').first;

    return path;
  }

  /// Open a payload. Queues until the user is past auth if needed.
  static Future<void> openFromData(Map<String, dynamic> data) async {
    final route = resolveRoute(data);
    if (route == null) {
      debugPrint('[DeepLinkRouter] No route for payload: $data');
      return;
    }
    await openRoute(route, arguments: _argumentsFor(route, data));
  }

  static Map<String, dynamic>? _argumentsFor(String route, Map<String, dynamic> data) {
    if (route.startsWith(AppRoutes.supportChat)) {
      final conversationId = data['conversationId']?.toString();
      if (conversationId != null && conversationId.isNotEmpty) {
        return {'conversationId': conversationId};
      }
    }
    return null;
  }

  static bool get _isLoggedIn {
    try {
      return SharedPrefs.isLoggedIn();
    } catch (_) {
      return false;
    }
  }

  static Future<void> openRoute(String route, {Map<String, dynamic>? arguments}) async {
    if (!_isLoggedIn) {
      debugPrint('[DeepLinkRouter] Not logged in — queuing $route');
      _pendingRoute = route;
      _pendingArguments = arguments;
      return;
    }

    // Hard gate: incomplete profile cannot deep-link into the app
    if (!ProfileGate.isComplete()) {
      debugPrint('[DeepLinkRouter] Profile incomplete — queuing $route');
      _pendingRoute = route;
      _pendingArguments = arguments;
      return;
    }

    final current = Get.currentRoute;
    if (_authRoutes.contains(current)) {
      debugPrint('[DeepLinkRouter] On auth route ($current) — queuing $route');
      _pendingRoute = route;
      _pendingArguments = arguments;
      return;
    }

    // Don't stack the same chat/support screen
    if (current == route) {
      debugPrint('[DeepLinkRouter] Already on $route — skip');
      return;
    }

    try {
      debugPrint('[DeepLinkRouter] Navigating to $route');
      await Get.toNamed(route, arguments: arguments);
    } catch (e) {
      debugPrint('[DeepLinkRouter] Navigation failed, queuing: $e');
      _pendingRoute = route;
      _pendingArguments = arguments;
    }
  }

  /// Call once the main shell is ready (post-login or cold start).
  static void consumePending() {
    final pending = _pendingRoute;
    if (pending == null) return;
    if (!_isLoggedIn) return;
    if (!ProfileGate.isComplete()) return;

    final current = Get.currentRoute;
    if (_authRoutes.contains(current)) return;

    final args = _pendingArguments;
    _pendingRoute = null;
    _pendingArguments = null;
    Future.delayed(const Duration(milliseconds: 350), () {
      if (_authRoutes.contains(Get.currentRoute)) return;
      if (!ProfileGate.isComplete()) return;
      if (Get.currentRoute == pending) return;
      Get.toNamed(pending, arguments: args);
    });
  }

  @visibleForTesting
  static void reset() {
    _pendingRoute = null;
    _pendingArguments = null;
  }
}
