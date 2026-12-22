import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/controllers/theme_controller.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:studiopass/core/theme/app_theme.dart';
import 'package:studiopass/core/widgets/va_background.dart';
import '../widgets/va_rows.dart';

class PreferencesScreen extends GetView<ProfileController> {
  const PreferencesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeController = Get.find<ThemeController>();

    // VA1: client Settings page: inner header, section label, grouped glass card with
    // 48 px rows, client switch (#0077B5 on, #607387 off). The old "Done" button only
    // went back, so the back arrow covers it.
    return VaScaffold(
      appBar: vaInnerAppBar(context, title: 'Settings'),
      body: ListView(
        padding: EdgeInsets.fromLTRB(19.w, 8.h, 19.w, 32.h),
        children: [
          _sectionLabel(context, 'Appearance & language'),
          _buildPreferencesCard(context, themeController),
        ],
      ),
    );
  }

  Widget _sectionLabel(BuildContext context, String text) {
    final colors = AppColorScheme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(5.w, 4.h, 5.w, 10.h),
      child: Text(
        text,
        style: TextStyle(color: colors.textPrimary, fontSize: 15.sp, fontWeight: FontWeight.w500),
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
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
        decoration: vaGlass(context, radius: 22.r),
        child: Column(
          children: [
            _row(
              context,
              label: 'Dark mode',
              trailing: _VaSwitch(
                value: isDark,
                onChanged: (value) {
                  final newTheme = value ? 'dark' : 'light';
                  themeController.setThemeMode(newTheme);
                  controller.updatePreferences(theme: newTheme);
                },
              ),
            ),
            Divider(height: 1, thickness: 1, color: colors.border),
            _row(
              context,
              label: 'Language',
              onTap: () => _showLanguageDialog(context, currentLanguage),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    currentLanguage == 'swahili' ? 'Swahili' : 'English',
                    style: TextStyle(color: colors.textSecondary, fontSize: 15.sp),
                  ),
                  SizedBox(width: 6.w),
                  Icon(LucideIcons.chevronDown, color: colors.textSecondary, size: 20.r),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _row(BuildContext context, {required String label, required Widget trailing, VoidCallback? onTap}) {
    final colors = AppColorScheme.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: 48.h),
        padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 6.h),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(color: colors.textPrimary, fontSize: 16.sp, fontWeight: FontWeight.w500),
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }

  void _showLanguageDialog(BuildContext context, String currentLanguage) {
    final colors = AppColorScheme.of(context);

    Get.defaultDialog(
      title: 'Select Language',
      titleStyle: TextStyle(fontFamily: AppFonts.display, color: colors.textPrimary, fontSize: 19.sp, fontWeight: FontWeight.w600),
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
          color: isSelected ? colors.chip : Colors.transparent,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: isSelected ? AppColors.primary : colors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? colors.accentText : colors.textPrimary,
            fontSize: 16.sp,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

/// VA1: client settings switch (46 x 26): #0077B5 track when on, #607387 when off, white knob.
class _VaSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const _VaSwitch({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 46.r,
          height: 26.r,
          padding: EdgeInsets.all(3.r),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          decoration: BoxDecoration(
            color: value ? const Color(0xFF0077B5) : const Color(0xFF607387),
            borderRadius: BorderRadius.circular(13.r),
          ),
          child: Container(
            width: 20.r,
            height: 20.r,
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          ),
        ),
      ),
    );
  }
}
