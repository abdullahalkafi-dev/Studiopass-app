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
      debugPrint("User is logged in. Attempting to refresh token...");
      final success = await ApiService.refreshAccessToken();
      if (success) {
        // Hard gate: incomplete profile (missing name and/or image) stays on completion
        final route = ProfileGate.postAuthRoute();
        debugPrint("Token refreshed. Navigating to $route.");
        Get.offAllNamed(route);
        return;
      } else {
        debugPrint("Token refresh failed. Clearing session.");
        await SharedPrefs.clear();
      }
    }

    debugPrint("Navigating to Onboarding.");
    Get.offAllNamed(AppRoutes.onboarding);
  }
}
