import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../profile/controllers/profile_controller.dart';
import 'package:studiopass/core/widgets/app_states.dart';
import 'package:studiopass/core/widgets/va_background.dart';
import 'package:studiopass/core/services/shared_prefs.dart';
import '../../../notification/controllers/notification_controller.dart';
import 'qr_scanner_modal.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key});

  /// VA1 (D7): "My Wallet" (Home) and the chat's balance chip open the Studio Credits hub.
  /// It replaced the old wallet bottom sheet; the hub shows the same balance and links.
  static void showWalletSheet(BuildContext context) {
    Get.toNamed(AppRoutes.studioCredits);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    final controller = Get.find<ProfileController>();

    return Obx(() {
      final user = controller.userProfile.value;
      final fullName = user?.fullName ?? '';
      final greetingName = fullName.isNotEmpty ? fullName.split(' ').first : 'there';
      final avatar = user?.avatar;
      final avatarUrl = ProfileController.resolveAvatarUrl(avatar);

      // VA1 client greeting: avatar 42, "Hi, Name" in Space Grotesk 600 20 (-0.7 tracking).
      // Our extras (D8) sit before the bell as the same glass round buttons: wallet pill and QR.
      return Row(
        children: [
          AppAvatar(url: avatarUrl, radius: 21.r),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              'Hi, $greetingName',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppFonts.display,
                color: colors.textPrimary,
                fontSize: 20.sp,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.7,
              ),
            ),
          ),
          SizedBox(width: 6.w),
          GestureDetector(
            onTap: () => HomeHeader.showWalletSheet(context),
            child: Container(
              height: _kRound,
              padding: EdgeInsets.symmetric(horizontal: 12.w),
              decoration: vaGlass(context, radius: _kRound / 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.wallet, color: colors.accentText, size: 16.sp),
                  SizedBox(width: 6.w),
                  Text(
                    'My Wallet',
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.w500,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(width: 6.w),
          _roundButton(
            context,
            icon: LucideIcons.scanQrCode,
            onTap: () => QrScannerModal.show(context),
          ),
          SizedBox(width: 6.w),
          const HomeBellButton(),
        ],
      );
    });
  }
}

/// Client header round glass button (.chips .round) - the bell is ~38 px on his screen
double get _kRound => 38.r;

Widget _roundButton(BuildContext context, {required IconData icon, required VoidCallback onTap}) {
  final colors = AppColorScheme.of(context);
  return GestureDetector(
    onTap: onTap,
    child: Container(
      width: _kRound,
      height: _kRound,
      decoration: vaGlass(context, circle: true),
      child: Icon(icon, color: colors.textPrimary, size: 18.sp),
    ),
  );
}

/// Bell with the client's orange dot when there are unread notifications
class HomeBellButton extends StatelessWidget {
  const HomeBellButton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    return GestureDetector(
      onTap: () {
        if (!SharedPrefs.isLoggedIn()) {
          Get.toNamed(AppRoutes.login);
        } else {
          Get.toNamed(AppRoutes.notifications);
        }
      },
      child: Container(
        width: _kRound,
        height: _kRound,
        decoration: vaGlass(context, circle: true),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(LucideIcons.bell, color: colors.textPrimary, size: 19.sp),
            Obx(() {
              if (!Get.isRegistered<NotificationController>()) return const SizedBox.shrink();
              if (Get.find<NotificationController>().unreadCount.value <= 0) {
                return const SizedBox.shrink();
              }
              return Positioned(
                top: 6.r,
                right: 7.r,
                child: Container(
                  width: 10.r,
                  height: 10.r,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF7622),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF171C20) : Colors.white,
                      width: 1.5,
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
