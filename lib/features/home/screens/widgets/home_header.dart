import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../chat/controllers/chat_controller.dart';
import '../../../profile/controllers/profile_controller.dart';
import 'package:studiopass/core/config/app_features.dart';
import 'package:studiopass/core/widgets/app_states.dart';
import 'qr_scanner_modal.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key});

  /// The wallet sheet; also opened from the chat's balance chip
  static void showWalletSheet(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final chatController = Get.isRegistered<ChatController>()
        ? Get.find<ChatController>()
        : Get.put(ChatController());

    // Refresh balance when opening modal
    chatController.fetchCreditBalance();

    Get.bottomSheet(
      Container(
        padding: EdgeInsets.all(24.w),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          border: Border.all(color: colors.border, width: 0.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: colors.textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
            ),
            SizedBox(height: 20.h),

            // Header Title & Close
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(10.r),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.account_balance_wallet_outlined,
                    color: AppColors.primary,
                    size: 24.r,
                  ),
                ),
                SizedBox(width: 12.w),
                Text(
                  'My Wallet',
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 20.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: Icon(Icons.close, color: colors.textSecondary, size: 22.r),
                  onPressed: () => Get.back(),
                ),
              ],
            ),
            SizedBox(height: 20.h),

            // Current Balance Box
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: colors.border, width: 0.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Available Studio Credits',
                    style: TextStyle(
                      color: colors.textSecondary,
                      fontSize: 13.sp,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Obx(() => Text(
                        '${chatController.remainingMessages.value} Studio Credits',
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontSize: 26.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      )),
                ],
              ),
            ),
            SizedBox(height: 24.h),

            // Buy Credits Button (hidden in the Play build)
            if (AppFeatures.paymentsEnabled) ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Get.back();
                  Get.toNamed(AppRoutes.subscriptions);
                },
                icon: Icon(Icons.add_shopping_cart, size: 20.r),
                label: Text(
                  'Buy Credits',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 14.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  elevation: 0,
                ),
              ),
            ),
            SizedBox(height: 12.h),
            ],

            // Payment History Button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Get.back();
                  Get.toNamed(AppRoutes.paymentHistory);
                },
                icon: Icon(Icons.history, size: 20.r),
                label: Text(
                  AppFeatures.paymentsEnabled ? 'Payment History' : 'Credit History',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.textPrimary,
                  padding: EdgeInsets.symmetric(vertical: 14.h),
                  side: BorderSide(color: colors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                ),
              ),
            ),
            SizedBox(height: 12.h),
          ],
        ),
      ),
      isScrollControlled: true,
    );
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

      return Row(
        children: [
          AppAvatar(url: avatarUrl, radius: 20.r),
          SizedBox(width: 10.w),
          Text(
            'Hi, $greetingName',
            style: TextStyle(
              color: colors.textOnPrimary,
              fontSize: 17.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: () => HomeHeader.showWalletSheet(context),
            child: Container(
              height: 32.h,
              padding: EdgeInsets.symmetric(horizontal: 10.w),
              decoration: BoxDecoration(
                color: colors.textOnPrimary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.account_balance_wallet_outlined,
                    color: colors.textOnPrimary,
                    size: 17.sp,
                  ),
                  SizedBox(width: 6.w),
                  Text(
                    'My Wallet',
                    style: TextStyle(
                      color: colors.textOnPrimary,
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(width: 8.w),
          GestureDetector(
            onTap: () => QrScannerModal.show(context),
            child: Container(
              width: 32.h,
              height: 32.h,
              decoration: BoxDecoration(
                color: colors.textOnPrimary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Icon(
                Icons.qr_code_scanner_rounded,
                color: colors.textOnPrimary,
                size: 18.sp,
              ),
            ),
          ),
        ],
      );
    });
  }
}
