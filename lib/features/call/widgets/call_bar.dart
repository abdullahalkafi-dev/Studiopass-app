import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import '../controllers/call_controller.dart';

/// Persistent call bar shown at the top of the screen during an active call.
/// Tapping it expands to the full CallScreen.
class CallBar extends GetView<CallController> {
  const CallBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (!controller.isActive) return const SizedBox.shrink();

      return GestureDetector(
        onTap: () {
          if (Get.currentRoute != AppRoutes.call) {
            Get.toNamed(AppRoutes.call);
          }
        },
        child: Container(
          margin: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
          decoration: BoxDecoration(
            color: const Color(0xFF0F5132), // WhatsApp active call dark green
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(
              color: const Color(0xFF25D366).withValues(alpha: 0.35),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF25D366).withValues(alpha: 0.25),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              // Pulsing Call Indicator
              Container(
                padding: EdgeInsets.all(6.r),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF25D366),
                ),
                child: Icon(
                  Icons.call_rounded,
                  size: 14.sp,
                  color: Colors.white,
                ),
              ),
              SizedBox(width: 10.w),

              // Call Station & Duration Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      controller.stationName.value.isNotEmpty
                          ? controller.stationName.value
                          : 'StudioPass Station',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13.5.sp,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      controller.state.value == CallState.connecting
                          ? 'Connecting...'
                          : 'Tap to return • ${controller.durationFormatted}',
                      style: TextStyle(
                        color: const Color(0xFFD1E7DD),
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),

              // Return Arrow
              Icon(
                Icons.keyboard_arrow_up_rounded,
                size: 24.sp,
                color: Colors.white.withValues(alpha: 0.8),
              ),
              SizedBox(width: 6.w),

              // End Call Button
              GestureDetector(
                onTap: () => controller.endCall(),
                child: Container(
                  width: 34.r,
                  height: 34.r,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFFDC3545),
                  ),
                  child: Icon(
                    Icons.call_end_rounded,
                    size: 16.sp,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
