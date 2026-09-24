import 'package:get/get.dart';
import 'package:studiopass/core/models/user_model.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/core/services/shared_prefs.dart';

/// Hard gate: listener cannot use Home/Main until name AND avatar exist.
class ProfileGate {
  static bool hasName(UserModel? user) =>
      (user?.fullName ?? '').trim().isNotEmpty;

  static bool hasAvatar(UserModel? user) =>
      (user?.avatar ?? '').trim().isNotEmpty;

  /// True only when both mandatory fields are present.
  static bool isComplete([UserModel? user]) {
    final profile = user ?? SharedPrefs.getUserProfile();
    if (profile == null) return false;
    return hasName(profile) && hasAvatar(profile);
  }

  /// Route after login/splash — never Main while incomplete.
  static String postAuthRoute() =>
      isComplete() ? AppRoutes.main : AppRoutes.profileCompletion;

  /// Navigate to Main only if gate passes; otherwise completion screen.
  static void goHomeIfAllowed() {
    if (isComplete()) {
      Get.offAllNamed(AppRoutes.main);
    } else {
      Get.offAllNamed(AppRoutes.profileCompletion);
    }
  }

  /// Force completion screen (stuck until name + image).
  static void enforce() {
    if (!isComplete()) {
      Get.offAllNamed(AppRoutes.profileCompletion);
    }
  }
}
