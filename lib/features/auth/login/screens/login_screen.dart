import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shimmer/shimmer.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/theme/app_text_styles.dart';
import 'package:studiopass/core/widgets/custom_button.dart';
import '../controllers/login_controller.dart';

class LoginScreen extends GetView<LoginController> {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
              "Enter Your Mobile Number",
              style: AppTextStyles.h1.copyWith(
                color: Colors.white,
                fontSize: 28.sp,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 12.h),
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: AppTextStyles.bodyMedium.copyWith(color: Colors.white70),
                children: [
                  const TextSpan(
                    text: "Studio Pass will need to verify your phone number. ",
                  ),
                  TextSpan(
                    text: "What's my number?",
                    style: TextStyle(color: AppColors.primary),
                  ),
                ],
              ),
            ),
            SizedBox(height: 40.h),

            // Country Selection Row
            Obx(() => AbsorbPointer(
              absorbing: controller.isLoadingLocation.value,
              child: controller.isLoadingLocation.value
                ? Shimmer.fromColors(
                    baseColor: Colors.white10,
                    highlightColor: Colors.white24,
                    child: Container(
                      width: 150.w,
                      height: 20.h,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                    ),
                  )
                : InkWell(
                    onTap: () => controller.selectCountry(context),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.arrow_drop_down, color: AppColors.primary),
                        SizedBox(width: 4.w),
                        Text(
                          controller.selectedCountry.value?.name ?? "Select Country",
                          style: AppTextStyles.bodyLarge.copyWith(
                            color: Colors.white,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ],
                    ),
                  ),
            )),

            SizedBox(height: 24.h),

            // Phone Number Input
            Obx(
              () => AbsorbPointer(
                absorbing: controller.isLoadingLocation.value,
                child: Container(
                  height: 56.h,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1D2E),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(color: AppColors.primary.withOpacity(0.5)),
                  ),
                  child: controller.isLoadingLocation.value
                    ? Shimmer.fromColors(
                        baseColor: Colors.white10,
                        highlightColor: Colors.white24,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white10,
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                      )
                    : Row(
                        children: [
                          // Country Code Picker Trigger
                          InkWell(
                            onTap: () => controller.selectCountry(context),
                            child: Container(
                              padding: EdgeInsets.symmetric(horizontal: 16.w),
                              child: Row(
                                children: [
                                  Text(
                                    "+${controller.selectedCountry.value?.phoneCode ?? '1'}",
                                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                                  ),
                                  Icon(Icons.arrow_drop_down, color: AppColors.primary),
                                ],
                              ),
                            ),
                          ),
                          VerticalDivider(color: Colors.white12, thickness: 1, indent: 12.h, endIndent: 12.h),
                          // Phone Number Field
                          Expanded(
                            child: TextFormField(
                              controller: controller.phoneController,
                              keyboardType: TextInputType.phone,
                              style: const TextStyle(color: Colors.white, fontSize: 18),
                              decoration: const InputDecoration(
                                hintText: 'Mobile Number',
                                hintStyle: TextStyle(color: Colors.white38),
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(horizontal: 16),
                              ),
                            ),
                          ),
                        ],
                      ),
                ),
              ),
            ),

            SizedBox(height: 32.h),
            Text(
              "We will send you a confirmation code via sms.",
              style: AppTextStyles.bodyMedium.copyWith(color: Colors.white70),
            ),

            const Spacer(),
            Obx(
              () => CustomButton(
                text: "Next",
                onPressed: controller.onNext,
                isLoading: controller.isLoading.value,
                backgroundColor: AppColors.primary,
              ),
            ),
            SizedBox(height: 40.h),
          ],
        ),
      ),
    );
  }
}
