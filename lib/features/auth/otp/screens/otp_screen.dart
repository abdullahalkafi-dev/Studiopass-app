import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pinput/pinput.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/theme/app_text_styles.dart';
import 'package:studiopass/core/widgets/custom_button.dart';
import '../controllers/otp_controller.dart';

class OtpScreen extends GetView<OtpController> {
  const OtpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final defaultPinTheme = PinTheme(
      width: 60.w,
      height: 60.h,
      textStyle: AppTextStyles.h2.copyWith(color: Colors.white),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1D2E),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: Colors.white12),
      ),
    );

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Get.back(),
        ),
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(height: 20.h),
            Text(
              "Verification Code",
              style: AppTextStyles.h1.copyWith(
                color: Colors.white,
                fontSize: 28.sp,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 12.h),
            Text(
              "Please enter the verification code sent to your mobile number.",
              style: AppTextStyles.bodyMedium.copyWith(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 48.h),

            Pinput(
              controller: controller.otpController,
              length: 4,
              defaultPinTheme: defaultPinTheme,
              focusedPinTheme: defaultPinTheme.copyWith(
                decoration: defaultPinTheme.decoration!.copyWith(
                  border: Border.all(color: AppColors.primary),
                ),
              ),
              onCompleted: (pin) => controller.verifyOtp(),
            ),

            SizedBox(height: 40.h),

            Obx(
              () => Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "Resend code in ",
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                  Text(
                    "00:${controller.timerCount.value.toString().padLeft(2, '0')}",
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: 24.h),

            Obx(
              () => TextButton(
                onPressed: controller.canResend.value
                    ? controller.resendOtp
                    : null,
                child: Text(
                  "Resend Code",
                  style: AppTextStyles.button.copyWith(
                    color: controller.canResend.value
                        ? AppColors.primary
                        : Colors.white24,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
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
