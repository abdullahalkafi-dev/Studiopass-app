import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import '../controllers/call_controller.dart';

class CallQueueScreen extends GetView<CallController> {
  const CallQueueScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Obx(() => PopScope(
      canPop: controller.state.value == CallState.idle,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && controller.state.value != CallState.idle) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Cancel Call?'),
              content: const Text('Are you sure you want to cancel this call request?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('No'),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    controller.cancelCall();
                  },
                  child: const Text('Yes, Cancel', style: TextStyle(color: Colors.red)),
                ),
              ],
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          child: Obx(() {
            // Navigate away when call ends (idle state)
            if (controller.state.value == CallState.idle) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (Get.currentRoute == '/call/queue') {
                  if (Navigator.canPop(context)) {
                    Get.back();
                  } else {
                    Get.offAllNamed('/main');
                  }
                }
              });
            }
            // Navigate to call screen when call is accepted
            else if (controller.state.value == CallState.connecting ||
                controller.state.value == CallState.active) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (Get.currentRoute == '/call/queue') {
                  Get.toNamed('/call');
                }
              });
            }

            return Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.w),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      onPressed: controller.state.value == CallState.idle
                          ? null
                          : () {
                              showDialog(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('Cancel Call?'),
                                  content: const Text('Are you sure you want to cancel this call request?'),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('No')),
                                    TextButton(
                                      onPressed: () {
                                        Navigator.pop(ctx);
                                        controller.cancelCall();
                                      },
                                      child: const Text('Yes, Cancel', style: TextStyle(color: Colors.red)),
                                    ),
                                  ],
                                ),
                              );
                            },
                      icon: Icon(Icons.arrow_back, color: colors.textPrimary),
                    ),
                  ),
                  SizedBox(height: 40.h),
                  SizedBox(
                    width: 24.r,
                    height: 24.r,
                    child: CircularProgressIndicator(strokeWidth: 2.r, color: AppColors.primary),
                  ),
                  SizedBox(height: 32.h),
                  Text(
                    controller.state.value == CallState.connecting
                        ? 'Connecting to'
                        : 'Waiting in Queue for',
                    style: TextStyle(color: colors.textSecondary, fontSize: 14.sp),
                  ),
                  SizedBox(height: 8.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        controller.stationName.value,
                        style: TextStyle(color: colors.textPrimary, fontSize: 22.sp, fontWeight: FontWeight.bold),
                      ),
                      if (controller.isStationActive.value) ...[
                        SizedBox(width: 6.w),
                        Icon(
                          Icons.verified,
                          color: AppColors.primary,
                          size: 20.sp,
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    controller.showName.value,
                    style: TextStyle(color: AppColors.primary, fontSize: 14.sp, fontWeight: FontWeight.w500),
                  ),
                  SizedBox(height: 24.h),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 14.r,
                          height: 14.r,
                          child: CircularProgressIndicator(strokeWidth: 1.5.r, color: Colors.orange),
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          controller.state.value == CallState.connecting
                              ? 'Connecting to studio...'
                              : 'Waiting in Studio Queue',
                          style: TextStyle(color: Colors.orange, fontSize: 13.sp, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 20.h),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 14.h),
                    decoration: BoxDecoration(
                      color: colors.cardBackground,
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(color: colors.divider.withValues(alpha: 0.5)),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.volume_up_outlined, color: AppColors.primary, size: 22.r),
                        SizedBox(height: 8.h),
                        Text(
                          'Thank you for calling. Please wait while the station completes the current call. Your call will be connected once accepted.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: colors.textSecondary, fontSize: 12.sp, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Padding(
                    padding: EdgeInsets.only(bottom: 40.h),
                    child: SizedBox(
                      width: double.infinity,
                      height: 48.h,
                      child: OutlinedButton(
                        onPressed: controller.state.value == CallState.idle
                            ? null
                            : () => controller.cancelCall(),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: Colors.red.withValues(alpha: 0.5)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
                        ),
                        child: Text('Cancel', style: TextStyle(color: Colors.red, fontSize: 15.sp, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    ));
  }
}
