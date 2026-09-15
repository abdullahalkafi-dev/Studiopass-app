import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/app_contents.dart';
import '../controllers/splash_controller.dart';

class SplashScreen extends GetView<SplashController> {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF061026),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Full-bleed listener hero artwork with natural center framing
          Image.asset(
            AppAssets.splashBg,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            alignment: Alignment.center,
          ),

          // 2. Ambient top & bottom vignette gradients for depth and smooth edge blending
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.20, 0.70, 1.0],
                  colors: [
                    const Color(0xFF061026).withValues(alpha: 0.60),
                    Colors.transparent,
                    Colors.transparent,
                    const Color(0xFF061026).withValues(alpha: 0.90),
                  ],
                ),
              ),
            ),
          ),

          // 3. Middle Logo with soft diffused dark shadow (clears face and headphones)
          Align(
            alignment: const Alignment(0, 0.18),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 1200),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) {
                return Opacity(
                  opacity: value,
                  child: Transform.scale(
                    scale: 0.92 + (0.08 * value),
                    child: child,
                  ),
                );
              },
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Multi-layer soft diffused dark shadow for crisp contrast over hoodie
                  Container(
                    width: 270.w,
                    height: 55.h,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30.r),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.92),
                          blurRadius: 36,
                          spreadRadius: 12,
                        ),
                        BoxShadow(
                          color: const Color(0xFF061026).withValues(alpha: 0.95),
                          blurRadius: 60,
                          spreadRadius: 24,
                        ),
                      ],
                    ),
                  ),
                  // StudioPass Logo
                  Image.asset(
                    AppAssets.appLogo,
                    width: 280.w,
                  ),
                ],
              ),
            ),
          ),

          // 4. Bottom Branding (Tagline + Cyan Progress Loader)
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.only(bottom: 28.h),
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 1400),
                  curve: Curves.easeOut,
                  builder: (context, value, child) {
                    return Opacity(opacity: value, child: child);
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Connect. Engage. Be Heard.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.90),
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.2,
                          shadows: const [
                            Shadow(blurRadius: 12, color: Colors.black, offset: Offset(0, 2)),
                          ],
                        ),
                      ),
                      SizedBox(height: 14.h),
                      SizedBox(
                        width: 20.w,
                        height: 20.w,
                        child: const CircularProgressIndicator(
                          strokeWidth: 2.2,
                          valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
