import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_contents.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/slide_up_animation.dart';
import '../controllers/onboarding_controller.dart';

class OnboardingScreen extends GetView<OnboardingController> {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // VA1: light status-bar icons over the dark welcome artwork
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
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
            Container(color: Colors.black.withValues(alpha: 0.4)),
            // Content
            Column(
              children: [
                // Top Section (Logo)
                Expanded(
                  flex: 6,
                  child: Center(
                    child: SlideUpAnimation(
                      delay: const Duration(milliseconds: 200),
                      child: Image.asset(AppAssets.appLogo, width: 320.w),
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
                      padding: EdgeInsets.symmetric(
                        horizontal: 30.w,
                        vertical: 40.h,
                      ),
                      child: Column(
                        children: [
                          // Two-Tone Welcome Header
                          SlideUpAnimation(
                            delay: const Duration(milliseconds: 400),
                            child: RichText(
                              textAlign: TextAlign.center,
                              text: TextSpan(
                                style: TextStyle(
                                  fontSize: 30.sp,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF1E293B),
                                  letterSpacing: -0.5,
                                ),
                                children: [
                                  const TextSpan(text: "Welcome to "),
                                  TextSpan(
                                    text: "StudioPass",
                                    style: TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(height: 14.h),
                          SlideUpAnimation(
                            delay: const Duration(milliseconds: 600),
                            child: Text(
                              AppStrings.welcomeSubtitle,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14.5.sp,
                                color: const Color(0xFF64748B),
                                fontWeight: FontWeight.w400,
                                height: 1.4,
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
      ),
    );
  }

  Widget _buildFooterText() {
    return Column(
      children: [
        RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            style: TextStyle(fontSize: 12.sp, color: Colors.black54),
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
            style: TextStyle(fontSize: 12.sp, color: Colors.black54),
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
