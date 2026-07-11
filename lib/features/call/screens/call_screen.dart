import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import '../controllers/call_controller.dart';

class CallScreen extends GetView<CallController> {
  const CallScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          // Show confirmation dialog
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('End Call?'),
              content: const Text('Are you sure you want to end this call?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    controller.endCall();
                  },
                  child: const Text('End Call', style: TextStyle(color: Colors.red)),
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
            switch (controller.state.value) {
              case CallState.connecting:
                return _buildConnectingView(colors);
              case CallState.active:
                return _buildActiveCallView(colors);
              case CallState.queued:
                return _buildQueuedView(colors);
              default:
                return _buildIdleView(colors);
            }
          }),
        ),
      ),
    );
  }

  Widget _buildIdleView(dynamic colors) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.phone_disabled, size: 48.r, color: colors.textSecondary),
          SizedBox(height: 16.h),
          Text(
            'No active call',
            style: TextStyle(color: colors.textSecondary, fontSize: 16.sp),
          ),
          SizedBox(height: 24.h),
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Go Back'),
          ),
        ],
      ),
    );
  }

  Widget _buildQueuedView(dynamic colors) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 24.r,
            height: 24.r,
            child: CircularProgressIndicator(
              strokeWidth: 2.r,
              color: AppColors.primary,
            ),
          ),
          SizedBox(height: 24.h),
          Text(
            'Connecting to',
            style: TextStyle(color: colors.textSecondary, fontSize: 14.sp),
          ),
          SizedBox(height: 8.h),
          Text(
            controller.stationName.value,
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 22.sp,
              fontWeight: FontWeight.bold,
            ),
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
                  'Waiting for operator...',
                  style: TextStyle(color: Colors.orange, fontSize: 13.sp, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          SizedBox(height: 32.h),
          OutlinedButton(
            onPressed: () => controller.cancelCall(),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: Colors.red.withValues(alpha: 0.5)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
            ),
            child: Text('Cancel', style: TextStyle(color: Colors.red, fontSize: 15.sp)),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectingView(dynamic colors) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100.r,
            height: 100.r,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(alpha: 0.1),
            ),
            child: Icon(Icons.person, size: 50.r, color: AppColors.primary),
          ),
          SizedBox(height: 24.h),
          Text(
            controller.operatorName.value.isNotEmpty
                ? controller.operatorName.value
                : 'Connecting...',
            style: TextStyle(color: colors.textPrimary, fontSize: 24.sp, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8.h),
          Text(
            controller.stationName.value,
            style: TextStyle(color: colors.textSecondary, fontSize: 16.sp),
          ),
          SizedBox(height: 32.h),
          SizedBox(
            width: 20.r,
            height: 20.r,
            child: CircularProgressIndicator(strokeWidth: 2.r, color: AppColors.primary),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveCallView(dynamic colors) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24.w),
      child: Column(
        children: [
          SizedBox(height: 60.h),
          Container(
            width: 90.r,
            height: 90.r,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(alpha: 0.1),
            ),
            child: Icon(Icons.person, size: 45.r, color: AppColors.primary),
          ),
          SizedBox(height: 16.h),
          Text(
            controller.operatorName.value,
            style: TextStyle(color: colors.textPrimary, fontSize: 22.sp, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 4.h),
          Text(
            controller.stationName.value,
            style: TextStyle(color: colors.textSecondary, fontSize: 14.sp),
          ),
          SizedBox(height: 8.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Text(
              controller.showName.value,
              style: TextStyle(color: AppColors.primary, fontSize: 12.sp, fontWeight: FontWeight.w500),
            ),
          ),
          SizedBox(height: 24.h),
          Text(
            controller.durationFormatted,
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 36.sp,
              fontWeight: FontWeight.w300,
            ),
          ),
          SizedBox(height: 8.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(width: 8.r, height: 8.r, decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.green)),
              SizedBox(width: 6.w),
              Text('Connected', style: TextStyle(color: Colors.green, fontSize: 12.sp, fontWeight: FontWeight.w500)),
            ],
          ),
          const Spacer(),
          _buildCallControls(colors),
          SizedBox(height: 40.h),
        ],
      ),
    );
  }

  Widget _buildCallControls(dynamic colors) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildControlButton(
          icon: controller.isMuted.value ? Icons.mic_off : Icons.mic,
          label: controller.isMuted.value ? 'Unmute' : 'Mute',
          color: controller.isMuted.value ? Colors.orange : colors.textPrimary,
          onTap: () => controller.toggleMute(),
        ),
        _buildControlButton(
          icon: Icons.phone_disabled,
          label: 'End Call',
          color: Colors.red,
          isLarge: true,
          onTap: () => controller.endCall(),
        ),
      ],
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    bool isLarge = false,
  }) {
    final size = isLarge ? 64.r : 52.r;
    final iconSize = isLarge ? 28.r : 22.r;

    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isLarge ? Colors.red : color.withValues(alpha: 0.1),
            ),
            child: Icon(icon, size: iconSize, color: isLarge ? Colors.white : color),
          ),
          SizedBox(height: 6.h),
          Text(label, style: TextStyle(color: AppColorScheme.of(Get.context!).textSecondary, fontSize: 11.sp)),
        ],
      ),
    );
  }
}
