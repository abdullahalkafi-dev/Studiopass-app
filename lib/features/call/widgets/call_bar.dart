import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import '../controllers/call_controller.dart';

/// Persistent call bar shown at the top of the screen during an active or queued call.
/// Tapping it expands to the full CallScreen.
class CallBar extends GetView<CallController> {
  const CallBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (!controller.isActive) return const SizedBox.shrink();

      final state = controller.state.value;
      final isQueuedOrRequesting = state == CallState.queued || state == CallState.requesting;
      final isConnecting = state == CallState.connecting;

      final Color barBg = isQueuedOrRequesting
          ? const Color(0xFF231F14)
          : const Color(0xFF0F5132);

      final Color borderColor = isQueuedOrRequesting
          ? Colors.amber.withValues(alpha: 0.45)
          : const Color(0xFF25D366).withValues(alpha: 0.4);

      final Color iconBg = isQueuedOrRequesting
          ? Colors.amber
          : const Color(0xFF25D366);

      final String subtitleText = isQueuedOrRequesting
          ? 'Calling... • Tap to return'
          : isConnecting
              ? 'Connecting... • Tap to return'
              : 'Connected • ${controller.durationFormatted} • Tap to return';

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
            color: barBg,
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(color: borderColor, width: 1),
            boxShadow: [
              BoxShadow(
                color: (isQueuedOrRequesting ? Colors.amber : const Color(0xFF25D366))
                    .withValues(alpha: 0.22),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              // Indicator Icon
              Container(
                padding: EdgeInsets.all(6.r),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: iconBg,
                ),
                child: Icon(
                  Icons.call_rounded,
                  size: 14.sp,
                  color: isQueuedOrRequesting ? Colors.black87 : Colors.white,
                ),
              ),
              SizedBox(width: 10.w),

              // Station & Subtitle Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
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
                        ),
                        if (controller.isStationActive.value) ...[
                          SizedBox(width: 4.w),
                          Icon(
                            Icons.verified,
                            color: AppColors.primary,
                            size: 14.sp,
                          ),
                        ],
                      ],
                    ),
                    Text(
                      subtitleText,
                      style: TextStyle(
                        color: isQueuedOrRequesting
                            ? Colors.amberAccent.withValues(alpha: 0.9)
                            : const Color(0xFFD1E7DD),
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

              // End / Cancel Call Button
              GestureDetector(
                onTap: () {
                  if (isQueuedOrRequesting) {
                    controller.cancelCall();
                  } else {
                    controller.endCall();
                  }
                },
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
