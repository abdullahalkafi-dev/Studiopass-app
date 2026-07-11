import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/app_contents.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/slide_up_animation.dart';
import '../controllers/onboarding_controller.dart';

class OnboardingScreen extends GetView<OnboardingController> {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background Image filling entire screen
          Image.asset(
            AppAssets.bgImage,
            fit: BoxFit.fill,
            width: double.infinity,
            height: double.infinity,
          ),
          // Subtle Dark Overlay
          Container(
            color: Colors.black.withOpacity(0.4),
          ),
          // Content
          Column(
            children: [
              // Top Section (Logo)
              Expanded(
                flex: 6,
                child: Center(
                  child: SlideUpAnimation(
                    delay: const Duration(milliseconds: 200),
                    child: Image.asset(
                      AppAssets.appLogo,
                      width: 320.w,
                    ),
                  ),
                ),
              ),
              // Bottom White Section with Curve
              Expanded(
                flex: 4,
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.elliptical(
                        MediaQuery.of(context).size.width,
                        100.w,
                      ),
                      topRight: Radius.elliptical(
                        MediaQuery.of(context).size.width,
                        100.w,
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 30.w, vertical: 40.h),
                    child: Column(
                      children: [
                        SlideUpAnimation(
                          delay: const Duration(milliseconds: 400),
                          child: Text(
                            AppStrings.welcome,
                            style: AppTextStyles.h1.copyWith(
                              color: Colors.black,
                              fontSize: 32.sp,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                        SizedBox(height: 16.h),
                        SlideUpAnimation(
                          delay: const Duration(milliseconds: 600),
                          child: Text(
                            AppStrings.welcomeSubtitle,
                            textAlign: TextAlign.center,
                            style: AppTextStyles.bodyLarge.copyWith(
                              color: Colors.black87,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const Spacer(),
                        SlideUpAnimation(
                          delay: const Duration(milliseconds: 800),
                          child: CustomButton(
                            text: AppStrings.next,
                            onPressed: controller.onNext,
                            backgroundColor: AppColors.primary,
                          ),
                        ),
                        SizedBox(height: 24.h),
                        SlideUpAnimation(
                          delay: const Duration(milliseconds: 1000),
                          child: _buildFooterText(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFooterText() {
    return Column(
      children: [
        RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            style: AppTextStyles.bodySmall.copyWith(color: Colors.black54),
            children: [
              const TextSpan(text: 'By using Studio pass you agree to the '),
              TextSpan(
                text: AppStrings.termsOfUse,
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 4.h),
        RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            style: AppTextStyles.bodySmall.copyWith(color: Colors.black54),
            children: [
              const TextSpan(text: 'You can check the '),
              TextSpan(
                text: AppStrings.privacyNotice,
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const TextSpan(
                text: ' for details on the processing of personal data.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}
