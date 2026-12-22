import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';
import 'package:studiopass/core/widgets/app_states.dart';
import 'package:studiopass/core/widgets/va_background.dart';
import 'package:studiopass/features/chat/controllers/chat_controller.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:studiopass/core/theme/app_theme.dart';
import 'package:studiopass/features/home/screens/widgets/qr_scanner_modal.dart';
import '../widgets/va_rows.dart';

class ProfileScreen extends GetView<ProfileController> {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final chat = Get.isRegistered<ChatController>() ? Get.find<ChatController>() : null;
    chat?.fetchCreditBalance();

    // VA1: client "More" page: Space Grotesk title, profile card (avatar 48, QR button),
    // one glass row per entry (36 icon circle, 17 w500 label, chevron), light Sign out pill.
    // Every entry opens the same screen as before; payment history and statements live
    // in the Studio Credits hub (D7).
    final gap = SizedBox(height: 8.h);
    return Scaffold(
      backgroundColor: Colors.transparent, // VA1: MainScreen paints the page background
      body: VaBackground(
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: () async {
              await controller.fetchProfile();
              chat?.fetchCreditBalance();
            },
            color: AppColors.primary,
            backgroundColor: colors.cardBackground,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(19.w, 14.h, 19.w, 32.h),
              children: [
                Padding(
                  padding: EdgeInsets.only(bottom: 16.h),
                  child: Text(
                    'More',
                    style: TextStyle(
                      fontFamily: AppFonts.display,
                      color: colors.textPrimary,
                      fontSize: 28.sp,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -1,
                    ),
                  ),
                ),
                _buildHeader(context),
                SizedBox(height: 12.h),
                if (chat != null)
                  Obx(() => vaLinkCard(
                        context,
                        icon: LucideIcons.plus,
                        title: 'Studio Credits',
                        subtitle: '${chat.remainingMessages.value} available',
                        onTap: () => Get.toNamed(AppRoutes.studioCredits),
                      ))
                else
                  vaLinkCard(
                    context,
                    icon: LucideIcons.plus,
                    title: 'Studio Credits',
                    onTap: () => Get.toNamed(AppRoutes.studioCredits),
                  ),
                gap,
                vaLinkCard(
                  context,
                  icon: LucideIcons.trophy,
                  title: 'My challenges',
                  onTap: () => Get.toNamed(AppRoutes.myChallenges),
                ),
                gap,
                vaLinkCard(
                  context,
                  icon: LucideIcons.user,
                  title: 'Edit profile',
                  onTap: () => Get.toNamed(AppRoutes.accountInformation),
                ),
                gap,
                vaLinkCard(
                  context,
                  icon: LucideIcons.settings,
                  title: 'Settings',
                  onTap: () => Get.toNamed(AppRoutes.preferences),
                ),
                gap,
                vaLinkCard(
                  context,
                  icon: LucideIcons.headphones,
                  title: 'Customer care',
                  onTap: () => Get.toNamed(AppRoutes.supportChat),
                ),
                gap,
                vaLinkCard(
                  context,
                  icon: LucideIcons.info,
                  title: 'About',
                  onTap: () => Get.toNamed(AppRoutes.about),
                ),
                SizedBox(height: 12.h),
                _signOutPill(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Client Sign out: very light full-width pill (42 high), accent text 15 w500
  Widget _signOutPill(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: () => _showLogoutDialog(context),
        child: Container(
          height: 42.h,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF14191C) : const Color(0x8CEAF3F9),
            borderRadius: BorderRadius.circular(21.r),
            border: dark ? Border.all(color: const Color(0x0DFFFFFF)) : null,
          ),
          child: Text(
            'Sign out',
            style: TextStyle(color: colors.accentText, fontSize: 15.sp, fontWeight: FontWeight.w500),
          ),
        ),
      ),
    );
  }

  /// Profile card: photo (48), name, "My profile" (opens account information), QR button
  Widget _buildHeader(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Obx(() {
      final user = controller.userProfile.value;
      final name = user?.fullName;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Get.toNamed(AppRoutes.accountInformation),
        child: Container(
          padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 16.h),
          decoration: vaGlass(context, radius: 20.r),
          child: Row(
            children: [
              Container(
                width: 48.r,
                height: 48.r,
                decoration: vaIconTile(context),
                clipBehavior: Clip.antiAlias,
                child: user?.avatar != null && user!.avatar!.isNotEmpty
                    ? AppNetworkImage(url: ProfileController.resolveAvatarUrl(user.avatar), fit: BoxFit.cover, fallback: _buildDefaultAvatar(context))
                    : _buildDefaultAvatar(context),
              ),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name != null && name.isNotEmpty ? name : 'Hi, there',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 17.sp,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                      ),
                    ),
                    SizedBox(height: 3.h),
                    Text('My profile', style: TextStyle(color: colors.textSecondary, fontSize: 14.sp)),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              // VA1: client QR button; opens the app's existing QR scanner
              VaRoundButton(
                icon: LucideIcons.qrCode,
                label: 'Scan a QR code',
                glass: false,
                onTap: () => QrScannerModal.show(context),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildDefaultAvatar(BuildContext context) {
    final colors = AppColorScheme.of(context);
    return Icon(LucideIcons.user, color: colors.accentText, size: 24.r);
  }

  void _showLogoutDialog(BuildContext context) {
    final colors = AppColorScheme.of(context);

    Get.defaultDialog(
      title: 'Sign out',
      titleStyle: TextStyle(color: colors.textPrimary, fontSize: 18.sp, fontWeight: FontWeight.bold),
      middleText: 'Are you sure you want to sign out?',
      middleTextStyle: TextStyle(color: colors.textSecondary, fontSize: 14.sp),
      backgroundColor: colors.cardBackground,
      radius: 16.r,
      actions: [
        OutlinedButton(
          onPressed: () => Get.back(),
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: AppColors.grey500),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
            padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
          ),
          child: Text('Cancel', style: TextStyle(color: colors.textPrimary)),
        ),
        ElevatedButton(
          onPressed: () {
            Get.back();
            controller.logout();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.redAccent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
            padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
          ),
          child: const Text('Sign out', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}
