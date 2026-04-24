import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/custom_button.dart';
import '../controllers/onboarding_controller.dart';

class OnboardingScreen extends GetView<OnboardingController> {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // Top Dark Section
          Expanded(
            flex: 6,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: Image.asset(
                    'assets/images/bg.png',
                    fit: BoxFit.cover,
                    opacity: const AlwaysStoppedAnimation(0.3),
                  ),
                ),
                SvgPicture.asset('assets/svgs/app_logo.svg', width: 180.w),
              ],
            ),
          ),
          // Bottom White Section with Curve
          Expanded(
            flex: 5,
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.elliptical(
                    MediaQuery.of(context).size.width,
                    100,
                  ),
                  topRight: Radius.elliptical(
                    MediaQuery.of(context).size.width,
                    100,
                  ),
                ),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 30.w, vertical: 40.h),
                child: Column(
                  children: [
                    Text(
                      'WELCOME',
                      style: AppTextStyles.h1.copyWith(
                        color: Colors.black,
                        fontSize: 32.sp,
                        letterSpacing: 1.2,
                      ),
                    ),
                    SizedBox(height: 16.h),
                    Text(
                      'Connect with your favorite radio and TV shows.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.bodyLarge.copyWith(
                        color: Colors.black87,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    CustomButton(
                      text: 'Next',
                      onPressed: controller.onNext,
                      backgroundColor: AppColors.primary,
                    ),
                    SizedBox(height: 24.h),
                    _buildFooterText(),
                  ],
                ),
              ),
            ),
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
                text: 'Terms of use',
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
                text: 'privacy Notice',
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
