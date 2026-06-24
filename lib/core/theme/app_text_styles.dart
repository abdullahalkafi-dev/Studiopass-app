import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'app_colors.dart';

class AppTextStyles {
  // Legacy static getters (dark mode defaults, for use outside widget tree)
  static TextStyle get h1 => TextStyle(
    fontSize: 24.sp,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
    letterSpacing: -0.5,
  );

  static TextStyle get h2 => TextStyle(
    fontSize: 20.sp,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static TextStyle get h3 => TextStyle(
    fontSize: 18.sp,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static TextStyle get bodyLarge => TextStyle(
    fontSize: 16.sp,
    fontWeight: FontWeight.normal,
    color: AppColors.textPrimary,
  );

  static TextStyle get bodyMedium => TextStyle(
    fontSize: 14.sp,
    fontWeight: FontWeight.normal,
    color: AppColors.textPrimary,
  );

  static TextStyle get bodySmall => TextStyle(
    fontSize: 12.sp,
    fontWeight: FontWeight.normal,
    color: AppColors.textSecondary,
  );

  static TextStyle get button => TextStyle(
    fontSize: 16.sp,
    fontWeight: FontWeight.bold,
    color: AppColors.textOnPrimary,
    letterSpacing: 1.25,
  );

  static TextStyle get caption => TextStyle(
    fontSize: 10.sp,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  // Theme-aware helpers (use these in widgets)
  static TextStyle h1Theme(BuildContext context) =>
      Theme.of(context).textTheme.displayLarge!;

  static TextStyle h2Theme(BuildContext context) =>
      Theme.of(context).textTheme.displayMedium!;

  static TextStyle h3Theme(BuildContext context) =>
      Theme.of(context).textTheme.displaySmall!;

  static TextStyle bodyLargeTheme(BuildContext context) =>
      Theme.of(context).textTheme.bodyLarge!;

  static TextStyle bodyMediumTheme(BuildContext context) =>
      Theme.of(context).textTheme.bodyMedium!;

  static TextStyle bodySmallTheme(BuildContext context) =>
      Theme.of(context).textTheme.bodySmall!;

  static TextStyle buttonTheme(BuildContext context) =>
      Theme.of(context).textTheme.labelLarge!;

  static TextStyle captionTheme(BuildContext context) =>
      Theme.of(context).textTheme.labelSmall!;
}
