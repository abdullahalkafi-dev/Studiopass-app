import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../theme/app_colors.dart';

class CustomProgressDialog extends StatelessWidget {
  final bool isSuccess;
  final String? message;

  const CustomProgressDialog({
    super.key,
    this.isSuccess = false,
    this.message,
  });

  static void show({bool isSuccess = false}) {
    Get.dialog(
      CustomProgressDialog(isSuccess: isSuccess),
      barrierDismissible: false,
    );
  }

  static void hide() {
    if (Get.isDialogOpen ?? false) {
      Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Center(
      child: Container(
        width: 140.w,
        height: 140.w,
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(24.r),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: isSuccess
                  ? Icon(
                      Icons.check_rounded,
                      color: AppColors.primary,
                      size: 60.w,
                      key: const ValueKey('success'),
                    )
                  : SizedBox(
                      width: 50.w,
                      height: 50.w,
                      child: CircularProgressIndicator(
                        strokeWidth: 4.w,
                        valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                        backgroundColor: colors.border,
                      ),
                      key: const ValueKey('loading'),
                    ),
            ),
            if (message != null) ...[
              SizedBox(height: 16.h),
              Text(
                message!,
                style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w500,
                  decoration: TextDecoration.none,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
