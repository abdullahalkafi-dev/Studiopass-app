import 'package:get/get.dart';
import 'package:flutter/foundation.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/services/shared_prefs.dart';
import 'package:studiopass/core/utils/profile_gate.dart';

class SplashController extends GetxController {
  @override
  void onInit() {
    super.onInit();
    _handleNavigation();
  }

  void _handleNavigation() async {
    // Brand moment only — 3s delay was pure dead time on slow networks
    await Future.delayed(const Duration(milliseconds: 800));

    if (SharedPrefs.isLoggedIn()) {
      // Ask the server for a new token only when the current one is (almost) expired. Refreshing on
      // every start rotates the token each time, and one lost response would end the session.
      if (ApiService.accessTokenNeedsRefresh()) {
        debugPrint("Access token missing or near expiry. Refreshing...");
        final result = await ApiService.refreshSession();

        if (result == RefreshResult.rejected) {
          // The server refused the token: the session is truly over
          debugPrint("Refresh token rejected. Clearing session.");
          await SharedPrefs.clearUserScope();
          Get.offAllNamed(AppRoutes.onboarding);
          return;
        }
        // ok: continue with the new token. unavailable (no signal, server restarting): continue with
        // the saved session; the first request that needs the server retries the refresh by itself.
        debugPrint("Refresh result: $result");
      }

      // Hard gate: incomplete profile (missing name and/or image) stays on completion
      final route = ProfileGate.postAuthRoute();
      debugPrint("Session available. Navigating to $route.");
      Get.offAllNamed(route);
      return;
    }

    debugPrint("Navigating to Onboarding.");
    Get.offAllNamed(AppRoutes.onboarding);
  }
}
