import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';

class ProfileScreen extends GetView<ProfileController> {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => controller.fetchProfile(),
          color: AppColors.primary,
          backgroundColor: AppColors.cardBackground,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                _buildHeader(),
                SizedBox(height: 24.h),
                // My Account Section
                _buildSectionTitle('My Account'),
                SizedBox(height: 12.h),
                _buildAccountSection(),
                SizedBox(height: 24.h),
                // Settings Section
                _buildSectionTitle('Settings'),
                SizedBox(height: 12.h),
                _buildSettingsSection(),
                SizedBox(height: 40.h),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Obx(() {
      final user = controller.userProfile.value;
      return Container(
        width: double.infinity,
        margin: EdgeInsets.symmetric(horizontal: 16.w),
        padding: EdgeInsets.all(20.w),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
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
                  ? Image.network(
                      ProfileController.resolveAvatarUrl(user.avatar),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _buildDefaultAvatar(),
                    )
                  : _buildDefaultAvatar(),
            ),
            SizedBox(width: 16.w),
            // Name
            Expanded(
              child: Text(
                user?.fullName != null && user!.fullName!.isNotEmpty ? user.fullName! : 'Hi, there',
                style: TextStyle(
                  color: Colors.white,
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

  Widget _buildDefaultAvatar() {
    return Container(
      color: AppColors.primary.withOpacity(0.3),
      child: Icon(Icons.person, color: Colors.white, size: 32.w),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Text(
        title,
        style: TextStyle(
          color: Colors.white,
          fontSize: 20.sp,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildAccountSection() {
    return _buildMenuCard([
      _buildMenuItem(
        icon: Icons.person_outline,
        title: 'Account Information',
        onTap: () => Get.toNamed(AppRoutes.accountInformation),
      ),
      _buildDivider(),
      _buildMenuItem(
        icon: Icons.subscriptions_outlined,
        title: 'Subscriptions',
        onTap: () => Get.toNamed(AppRoutes.subscriptions),
      ),
      _buildDivider(),
      _buildMenuItem(
        icon: Icons.history,
        title: 'Payment History',
        onTap: () => Get.toNamed(AppRoutes.paymentHistory),
      ),
      _buildDivider(),
      _buildMenuItem(
        icon: Icons.tune,
        title: 'Preferences',
        onTap: () => Get.toNamed(AppRoutes.preferences),
      ),
    ]);
  }

  Widget _buildSettingsSection() {
    return _buildMenuCard([
      _buildMenuItem(
        icon: Icons.help_outline,
        title: 'Customer Care',
        onTap: () {},
      ),
      _buildDivider(),
      _buildMenuItem(
        icon: Icons.info_outline,
        title: 'About',
        onTap: () => Get.toNamed(AppRoutes.about),
      ),
      _buildDivider(),
      _buildMenuItem(
        icon: Icons.logout,
        title: 'Logout',
        onTap: () => _showLogoutDialog(),
        iconColor: Colors.redAccent,
        titleColor: Colors.redAccent,
      ),
    ]);
  }

  Widget _buildMenuCard(List<Widget> children) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16.w),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? iconColor,
    Color? titleColor,
  }) {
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
                  color: titleColor ?? Colors.white,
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

  Widget _buildDivider() {
    return Divider(
      height: 1,
      color: Colors.white.withOpacity(0.05),
      indent: 16.w,
      endIndent: 16.w,
    );
  }

  void _showLogoutDialog() {
    Get.defaultDialog(
      title: 'Logout',
      titleStyle: TextStyle(color: Colors.white, fontSize: 18.sp, fontWeight: FontWeight.bold),
      middleText: 'Are you sure you want to logout?',
      middleTextStyle: TextStyle(color: AppColors.grey500, fontSize: 14.sp),
      backgroundColor: AppColors.cardBackground,
      radius: 16.r,
      actions: [
        OutlinedButton(
          onPressed: () => Get.back(),
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: AppColors.grey500),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
            padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
          ),
          child: Text('Cancel', style: TextStyle(color: Colors.white)),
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
          child: Text('Logout', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}
