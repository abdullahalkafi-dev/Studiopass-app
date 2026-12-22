import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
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

      // VA1: header sits on the page (no blue block): avatar, greeting, wallet pill, QR, bell
      return Row(
        children: [
          AppAvatar(url: avatarUrl, radius: 22.r),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              'Hi, $greetingName',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 21.sp,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
          ),
          SizedBox(width: 6.w),
          GestureDetector(
            onTap: () => HomeHeader.showWalletSheet(context),
            child: Container(
              height: 38.r,
              padding: EdgeInsets.symmetric(horizontal: 11.w),
              decoration: vaGlass(context, radius: 19.r),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.account_balance_wallet_outlined, color: colors.accentText, size: 17.sp),
                  SizedBox(width: 5.w),
                  Text(
                    'My Wallet',
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(width: 7.w),
          _roundButton(
            context,
            icon: Icons.qr_code_scanner_rounded,
            onTap: () => QrScannerModal.show(context),
          ),
          SizedBox(width: 7.w),
          const HomeBellButton(),
        ],
      );
    });
  }
}

Widget _roundButton(BuildContext context, {required IconData icon, required VoidCallback onTap}) {
  final colors = AppColorScheme.of(context);
  return GestureDetector(
    onTap: onTap,
    child: Container(
      width: 38.r,
      height: 38.r,
      decoration: vaGlass(context, circle: true),
      child: Icon(icon, color: colors.textPrimary, size: 19.sp),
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
        width: 38.r,
        height: 38.r,
        decoration: vaGlass(context, circle: true),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(Icons.notifications_none_rounded, color: colors.textPrimary, size: 21.sp),
            Obx(() {
              if (!Get.isRegistered<NotificationController>()) return const SizedBox.shrink();
              if (Get.find<NotificationController>().unreadCount.value <= 0) {
                return const SizedBox.shrink();
              }
              return Positioned(
                top: 7.r,
                right: 8.r,
                child: Container(
                  width: 9.r,
                  height: 9.r,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF7A1A),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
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
