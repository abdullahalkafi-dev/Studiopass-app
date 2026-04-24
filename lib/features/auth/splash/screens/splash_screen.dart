import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_contents.dart';
import '../controllers/splash_controller.dart';

class SplashScreen extends GetView<SplashController> {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand, // Ensure stack fills the entire screen
        children: [
          // Background Image filling entire screen
          Image.asset(
            AppAssets.bgImage,
            fit: BoxFit.fill, // Force fill both sides
            width: double.infinity,
            height: double.infinity,
          ),
          // Dark Overlay for readability
          Container(color: Colors.black.withValues(alpha: 0.6)),
          // Centered Logo with Animation
          Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.0, end: 1.0),
              duration: const Duration(seconds: 2),
              curve: Curves.easeIn,
              builder: (context, value, child) {
                return Opacity(opacity: value, child: child);
              },
              child: Image.asset(
                AppAssets.appLogo,
                width: 250.w,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
