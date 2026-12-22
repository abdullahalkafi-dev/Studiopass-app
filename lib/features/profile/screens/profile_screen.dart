import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/config/app_features.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';
import 'package:studiopass/core/widgets/app_states.dart';

class ProfileScreen extends GetView<ProfileController> {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => controller.fetchProfile(),
          color: AppColors.primary,
          backgroundColor: colors.cardBackground,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                _buildHeader(context),
                SizedBox(height: 24.h),
                // My Account Section
                _buildSectionTitle(context, 'My Account'),
                SizedBox(height: 12.h),
                _buildAccountSection(context),
                SizedBox(height: 24.h),
                // Settings Section
                _buildSectionTitle(context, 'Settings'),
                SizedBox(height: 12.h),
                _buildSettingsSection(context),
                SizedBox(height: 40.h),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Obx(() {
      final user = controller.userProfile.value;
      return Container(
        width: double.infinity,
        margin: EdgeInsets.symmetric(horizontal: 16.w),
        padding: EdgeInsets.all(20.w),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Row(
          children: [
            // Avatar
            Container(
              width: 64.w,
              height: 64.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withOpacity(0.2),
              ),
              clipBehavior: Clip.antiAlias,
              child: user?.avatar != null && user!.avatar!.isNotEmpty
                  ? AppNetworkImage(url: ProfileController.resolveAvatarUrl(user.avatar), fit: BoxFit.cover, fallback: _buildDefaultAvatar(context))
                  : _buildDefaultAvatar(context),
            ),
            SizedBox(width: 16.w),
            // Name
            Expanded(
              child: Text(
                user?.fullName != null && user!.fullName!.isNotEmpty ? user.fullName! : 'Hi, there',
                style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildDefaultAvatar(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Container(
      color: AppColors.primary.withOpacity(0.3),
      child: Icon(Icons.person, color: colors.textOnPrimary, size: 32.w),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    final colors = AppColorScheme.of(context);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Text(
        title,
        style: TextStyle(
          color: colors.textPrimary,
          fontSize: 20.sp,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildAccountSection(BuildContext context) {
    return _buildMenuCard(context, [
      _buildMenuItem(
        context,
        icon: Icons.person_outline,
        title: 'Account Information',
        onTap: () => Get.toNamed(AppRoutes.accountInformation),
      ),
      _buildDivider(context),
      if (AppFeatures.paymentsEnabled) ...[
        _buildMenuItem(
          context,
          icon: Icons.subscriptions_outlined,
          title: 'Buy Studio Credits',
          onTap: () => Get.toNamed(AppRoutes.subscriptions),
        ),
        _buildDivider(context),
      ],
      _buildMenuItem(
        context,
        icon: Icons.history,
        title: AppFeatures.paymentsEnabled ? 'Payment History' : 'Credit History',
        onTap: () => Get.toNamed(AppRoutes.paymentHistory),
      ),
      _buildDivider(context),
      _buildMenuItem(
        context,
        icon: Icons.receipt_long_outlined,
        title: 'My Statements',
        onTap: () => Get.toNamed(AppRoutes.statements),
      ),
      _buildDivider(context),
      _buildMenuItem(
        context,
        icon: Icons.emoji_events_outlined,
        title: 'My Challenges',
        onTap: () => Get.toNamed(AppRoutes.myChallenges),
      ),
      _buildDivider(context),
      _buildMenuItem(
        context,
        icon: Icons.tune,
        title: 'Preferences',
        onTap: () => Get.toNamed(AppRoutes.preferences),
      ),
    ]);
  }

  Widget _buildSettingsSection(BuildContext context) {
    return _buildMenuCard(context, [
      _buildMenuItem(
        context,
        icon: Icons.help_outline,
        title: 'Customer Care',
        onTap: () => Get.toNamed(AppRoutes.supportChat),
      ),
      _buildDivider(context),
      _buildMenuItem(
        context,
        icon: Icons.info_outline,
        title: 'About',
        onTap: () => Get.toNamed(AppRoutes.about),
      ),
      _buildDivider(context),
      _buildMenuItem(
        context,
        icon: Icons.logout,
        title: 'Logout',
        onTap: () => _showLogoutDialog(context),
        iconColor: Colors.redAccent,
        titleColor: Colors.redAccent,
      ),
    ]);
  }

  Widget _buildMenuCard(BuildContext context, List<Widget> children) {
    final colors = AppColorScheme.of(context);

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16.w),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? iconColor,
    Color? titleColor,
  }) {
    final colors = AppColorScheme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20.r),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        child: Row(
          children: [
            Container(
              width: 40.w,
              height: 40.w,
              decoration: BoxDecoration(
                color: (iconColor ?? AppColors.grey500).withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor ?? AppColors.grey500, size: 20.w),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: titleColor ?? colors.textPrimary,
                  fontSize: 16.sp,
                ),
              ),
            ),
            Icon(Icons.chevron_right, color: AppColors.grey500, size: 24.w),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Divider(
      height: 1,
      color: colors.divider,
      indent: 16.w,
      endIndent: 16.w,
    );
  }

  void _showLogoutDialog(BuildContext context) {
    final colors = AppColorScheme.of(context);

    Get.defaultDialog(
      title: 'Logout',
      titleStyle: TextStyle(color: colors.textPrimary, fontSize: 18.sp, fontWeight: FontWeight.bold),
      middleText: 'Are you sure you want to logout?',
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
          child: const Text('Logout', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}
