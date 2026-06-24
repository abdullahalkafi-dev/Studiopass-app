import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/controllers/theme_controller.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';

class PreferencesScreen extends GetView<ProfileController> {
  const PreferencesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeController = Get.find<ThemeController>();
    final colors = AppColorScheme.of(context);

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colors.textPrimary),
          onPressed: () => Get.back(),
        ),
        title: Text(
          'Preferences',
          style: TextStyle(color: colors.textPrimary, fontSize: 18.sp, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Column(
            children: [
              SizedBox(height: 32.h),
              // Preferences Card
              _buildPreferencesCard(context, themeController),
              SizedBox(height: 40.h),
              // Next Button
              SizedBox(
                width: double.infinity,
                height: 56.h,
                child: ElevatedButton(
                  onPressed: () => Get.back(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16.r),
                    ),
                  ),
                  child: Text(
                    'Next',
                    style: TextStyle(
                      color: colors.textOnPrimary,
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreferencesCard(BuildContext context, ThemeController themeController) {
    final colors = AppColorScheme.of(context);

    return Obx(() {
      final prefs = controller.userProfile.value?.preferences;
      final currentLanguage = prefs?.language ?? 'english';
      final isDark = themeController.isDark;

      return Container(
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Column(
          children: [
            // Dark Mode Toggle
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Dark Mode',
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 16.sp,
                      ),
                    ),
                  ),
                  Switch(
                    value: isDark,
                    onChanged: (value) {
                      final newTheme = value ? 'dark' : 'light';
                      themeController.setThemeMode(newTheme);
                      controller.updatePreferences(theme: newTheme);
                    },
                    activeColor: AppColors.primary,
                    activeTrackColor: AppColors.primary.withOpacity(0.3),
                    inactiveThumbColor: AppColors.grey500,
                    inactiveTrackColor: AppColors.grey500.withOpacity(0.3),
                  ),
                ],
              ),
            ),
            Divider(
              height: 1,
              color: colors.divider,
              indent: 16.w,
              endIndent: 16.w,
            ),
            // Language Dropdown
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Language',
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontSize: 16.sp,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _showLanguageDialog(context, currentLanguage),
                    child: Row(
                      children: [
                        Text(
                          currentLanguage == 'swahili' ? 'Swahili' : 'English',
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 14.sp,
                          ),
                        ),
                        SizedBox(width: 4.w),
                        Icon(
                          Icons.keyboard_arrow_down,
                          color: colors.textSecondary,
                          size: 24.w,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  void _showLanguageDialog(BuildContext context, String currentLanguage) {
    final colors = AppColorScheme.of(context);

    Get.defaultDialog(
      title: 'Select Language',
      titleStyle: TextStyle(color: colors.textPrimary, fontSize: 18.sp, fontWeight: FontWeight.bold),
      backgroundColor: colors.cardBackground,
      radius: 16.r,
      content: Column(
        children: [
          _buildLanguageOption(context, 'English', 'english', currentLanguage),
          SizedBox(height: 8.h),
          _buildLanguageOption(context, 'Swahili', 'swahili', currentLanguage),
        ],
      ),
    );
  }

  Widget _buildLanguageOption(BuildContext context, String label, String value, String currentLanguage) {
    final colors = AppColorScheme.of(context);
    final isSelected = currentLanguage == value;

    return GestureDetector(
      onTap: () {
        controller.updatePreferences(language: value);
        Get.back();
      },
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withOpacity(0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: isSelected ? AppColors.primary : colors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppColors.primary : colors.textPrimary,
            fontSize: 16.sp,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
