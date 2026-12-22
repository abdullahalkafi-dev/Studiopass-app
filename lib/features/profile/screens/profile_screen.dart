import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';
import 'package:studiopass/core/widgets/app_states.dart';
import 'package:studiopass/core/widgets/va_background.dart';
import 'package:studiopass/features/chat/controllers/chat_controller.dart';
import 'studio_credits_screen.dart';

class ProfileScreen extends GetView<ProfileController> {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final chat = Get.isRegistered<ChatController>() ? Get.find<ChatController>() : null;
    chat?.fetchCreditBalance();

    // VA1: client "More" page: big title, profile card, one card per entry, Sign out pill.
    // Every entry opens the same screen as before; payment history and statements moved
    // into the Studio Credits hub (D7).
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
              padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 32.h),
              children: [
                Padding(
                  padding: EdgeInsets.only(left: 2.w, bottom: 14.h),
                  child: Text(
                    'More',
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 28.sp,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
                _buildHeader(context),
                SizedBox(height: 12.h),
                if (chat != null)
                  Obx(() => vaLinkCard(
                        context,
                        icon: Icons.add_rounded,
                        title: 'Studio Credits',
                        subtitle: '${chat.remainingMessages.value} available',
                        onTap: () => Get.toNamed(AppRoutes.studioCredits),
                      ))
                else
                  vaLinkCard(
                    context,
                    icon: Icons.add_rounded,
                    title: 'Studio Credits',
                    onTap: () => Get.toNamed(AppRoutes.studioCredits),
                  ),
                SizedBox(height: 10.h),
                vaLinkCard(
                  context,
                  icon: Icons.emoji_events_outlined,
                  title: 'My challenges',
                  onTap: () => Get.toNamed(AppRoutes.myChallenges),
                ),
                SizedBox(height: 10.h),
                vaLinkCard(
                  context,
                  icon: Icons.person_outline_rounded,
                  title: 'Edit profile',
                  onTap: () => Get.toNamed(AppRoutes.accountInformation),
                ),
                SizedBox(height: 10.h),
                vaLinkCard(
                  context,
                  icon: Icons.settings_outlined,
                  title: 'Settings',
                  onTap: () => Get.toNamed(AppRoutes.preferences),
                ),
                SizedBox(height: 10.h),
                vaLinkCard(
                  context,
                  icon: Icons.headset_mic_outlined,
                  title: 'Customer care',
                  onTap: () => Get.toNamed(AppRoutes.supportChat),
                ),
                SizedBox(height: 10.h),
                vaLinkCard(
                  context,
                  icon: Icons.info_outline_rounded,
                  title: 'About',
                  onTap: () => Get.toNamed(AppRoutes.about),
                ),
                SizedBox(height: 14.h),
                GestureDetector(
                  onTap: () => _showLogoutDialog(context),
                  child: Container(
                    height: 50.h,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.inputBackground,
                      borderRadius: BorderRadius.circular(25.r),
                    ),
                    child: Text(
                      'Sign out',
                      style: TextStyle(color: colors.accentText, fontSize: 16.sp, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Profile card: photo, name, "My profile" (opens account information)
  Widget _buildHeader(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      final user = controller.userProfile.value;
      final name = user?.fullName;
      return GestureDetector(
        onTap: () => Get.toNamed(AppRoutes.accountInformation),
        child: Container(
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: colors.cardBackground,
            borderRadius: BorderRadius.circular(21.r),
            border: Border.all(color: colors.cardBorder),
            boxShadow: isDark
                ? null
                : const [BoxShadow(color: Color(0x0D0D4769), blurRadius: 18, offset: Offset(0, 5))],
          ),
          child: Row(
            children: [
              Container(
                width: 58.w,
                height: 58.w,
                decoration: BoxDecoration(shape: BoxShape.circle, color: colors.chip),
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
                      style: TextStyle(color: colors.textPrimary, fontSize: 19.sp, fontWeight: FontWeight.w700),
                    ),
                    SizedBox(height: 2.h),
                    Text('My profile', style: TextStyle(color: colors.textSecondary, fontSize: 14.sp)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: colors.textSecondary, size: 24.r),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildDefaultAvatar(BuildContext context) {
    final colors = AppColorScheme.of(context);
    return Icon(Icons.person, color: colors.accentText, size: 30.w);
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
