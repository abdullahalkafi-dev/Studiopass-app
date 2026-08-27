import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pinput/pinput.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/widgets/custom_button.dart';
import '../controllers/otp_controller.dart';

class OtpScreen extends GetView<OtpController> {
  const OtpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    final defaultPinTheme = PinTheme(
      width: 72.w,
      height: 72.h,
      textStyle: TextStyle(
        fontSize: 26.sp,
        color: colors.textPrimary,
        fontWeight: FontWeight.bold,
      ),
      decoration: BoxDecoration(
        color: colors.inputBackground,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: colors.border,
          width: 1.5,
        ),
      ),
    );

    final focusedPinTheme = defaultPinTheme.copyWith(
      decoration: defaultPinTheme.decoration!.copyWith(
        border: Border.all(
          color: AppColors.primary,
          width: 2.0,
        ),
        color: colors.surface,
      ),
    );

    final submittedPinTheme = defaultPinTheme.copyWith(
      decoration: defaultPinTheme.decoration!.copyWith(
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.5),
          width: 1.5,
        ),
        color: colors.surface,
      ),
    );

    final errorPinTheme = defaultPinTheme.copyWith(
      decoration: defaultPinTheme.decoration!.copyWith(
        border: Border.all(
          color: AppColors.error,
          width: 2.0,
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colors.textPrimary),
          onPressed: () => Get.back(),
        ),
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 20.h),
            Text(
              "Enter 4-digit code",
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 32.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 16.h),
            RichText(
              text: TextSpan(
                style: TextStyle(color: colors.textSecondary, fontSize: 16.sp),
                children: [
                  const TextSpan(text: "We sent a verification code to your number "),
                  TextSpan(
                    text: "${controller.countryCode} ${controller.phone}",
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 48.h),
            
            Center(
              child: Pinput(
                controller: controller.otpController,
                focusNode: controller.focusNode,
                autofocus: true,
                keyboardType: TextInputType.number,
                showCursor: true,
                isCursorAnimationEnabled: true,
                length: 4,
                defaultPinTheme: defaultPinTheme,
                focusedPinTheme: focusedPinTheme,
                submittedPinTheme: submittedPinTheme,
                errorPinTheme: errorPinTheme,
                onCompleted: (pin) => controller.verifyOtp(),
              ),
            ),
            
            SizedBox(height: 40.h),
            
            Center(
              child: Obx(() => RichText(
                text: TextSpan(
                  style: TextStyle(color: colors.textSecondary, fontSize: 14.sp),
                  children: [
                    const TextSpan(text: "Didn't receive code? "),
                    WidgetSpan(
                      child: InkWell(
                        onTap: controller.canResend.value ? controller.resendOtp : null,
                        child: Text(
                          controller.canResend.value ? "Resend" : "Resend in ${controller.timerCount.value}s",
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              )),
            ),
            const Spacer(),
            CustomButton(
              text: "Verify",
              onPressed: controller.verifyOtp,
              backgroundColor: AppColors.primary,
            ),
            SizedBox(height: 40.h),
          ],
        ),
      ),
    );
  }
}
