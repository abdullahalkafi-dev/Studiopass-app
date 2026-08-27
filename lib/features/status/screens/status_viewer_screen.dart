import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/models/status_model.dart';
import '../controllers/status_controller.dart';

class StatusViewerScreen extends GetView<StatusController> {
  const StatusViewerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    // Record view when screen opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final status = controller.currentStatus;
      if (status != null) {
        controller.recordView(status.id);
      }
    });

    return Scaffold(
      backgroundColor: Colors.black,
      body: Obx(() {
        final station = controller.currentStation;
        final status = controller.currentStatus;

        if (station == null || status == null) {
          return Center(
            child: Text(
              'No status to display',
              style: TextStyle(color: Colors.white, fontSize: 16.sp),
            ),
          );
        }

        return _buildViewer(context, colors, station, status);
      }),
    );
  }

  Widget _buildViewer(
    BuildContext context,
    AppColorScheme colors,
    StationWithStatuses station,
    StatusModel status,
  ) {
    return Stack(
      children: [
        // Full-screen content
        GestureDetector(
          onTapDown: (details) {
            final width = MediaQuery.of(context).size.width;
            final tapX = details.localPosition.dx;
            if (tapX < width / 3) {
              controller.previousStatus();
            } else if (tapX > width * 2 / 3) {
              controller.nextStatus();
            }
            // Middle tap does nothing (pause/play for future video)
          },
          child: SizedBox.expand(
            child: status.hasMedia
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        _resolveMinioUrl(status.media!),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(color: Colors.black),
                      ),
                      // Dark overlay for text readability
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withOpacity(0.3),
                              Colors.black.withOpacity(0.5),
                              Colors.black.withOpacity(0.3),
                            ],
                          ),
                        ),
                      ),
                      // Text content overlay
                      Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 32.w),
                          child: Text(
                            status.content,
                            style: TextStyle(
                              fontSize: 22.sp,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              height: 1.4,
                              shadows: [
                                Shadow(blurRadius: 12, color: Colors.black, offset: const Offset(0, 2)),
                                Shadow(blurRadius: 24, color: Colors.black87),
                              ],
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ],
                  )
                : _buildTextFallback(status, colors),
          ),
        ),

        // Gradient overlays
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Container(
            height: 120.h,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(0.7),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            height: 100.h,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Colors.black.withOpacity(0.7),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),

        // Progress bars at top
        Positioned(
          top: MediaQuery.of(context).padding.top + 8.h,
          left: 12.w,
          right: 12.w,
          child: _buildProgressBars(colors),
        ),

        // Header (back + station info)
        Positioned(
          top: MediaQuery.of(context).padding.top + 20.h,
          left: 12.w,
          right: 12.w,
          child: _buildHeader(colors, station, status),
        ),

        // View count at bottom left
        Positioned(
          bottom: 32.h,
          left: 20.w,
          child: _buildViewCount(status),
        ),

        // Navigation arrows
        Positioned(
          top: 0,
          bottom: 0,
          left: 4.w,
          child: _buildArrowButton(
            icon: Icons.chevron_left,
            onTap: () => controller.previousStatus(),
          ),
        ),
        Positioned(
          top: 0,
          bottom: 0,
          right: 4.w,
          child: _buildArrowButton(
            icon: Icons.chevron_right,
            onTap: () => controller.nextStatus(),
          ),
        ),

        // Back button
        Positioned(
          top: MediaQuery.of(context).padding.top + 16.h,
          left: 12.w,
          child: GestureDetector(
            onTap: () => Get.back(),
            child: Icon(
              Icons.arrow_back,
              color: Colors.white,
              size: 24.w,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProgressBars(AppColorScheme colors) {
    final totalStatuses = controller.totalStatusesForCurrentStation;
    final currentIndex = controller.selectedStatusIndex.value;

    return Row(
      children: List.generate(totalStatuses, (index) {
        final isActive = index == currentIndex;
        final isPast = index < currentIndex;

        return Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 2.w),
            child: Container(
              height: 3.h,
              decoration: BoxDecoration(
                color: isPast
                    ? Colors.white
                    : isActive
                        ? Colors.white
                        : Colors.white.withOpacity(0.3),
                borderRadius: BorderRadius.circular(2.r),
              ),
              child: isActive
                  ? LinearProgressIndicator(
                      value: 1.0,
                      backgroundColor: Colors.white.withOpacity(0.3),
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    )
                  : null,
            ),
          ),
        );
      }),
    );
  }

  Widget _buildHeader(AppColorScheme colors, StationWithStatuses station, StatusModel status) {
    return Row(
      children: [
        SizedBox(width: 32.w), // Space for back button
        // Station avatar
        Container(
          width: 40.w,
          height: 40.w,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primary, width: 2.w),
          ),
          child: ClipOval(
            child: station.station.logo != null && station.station.logo!.isNotEmpty
                ? Image.network(
                    _resolveMinioUrl(station.station.logo!),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _buildDefaultAvatar(),
                  )
                : _buildDefaultAvatar(),
          ),
        ),
        SizedBox(width: 10.w),
        // Station name + time
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      station.station.name,
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (station.station.isVerified) ...[
                    SizedBox(width: 4.w),
                    Icon(Icons.verified, size: 16.w, color: AppColors.primary),
                  ],
                ],
              ),
              SizedBox(height: 2.h),
              Text(
                'Today, ${_formatTime(status.createdAt)}',
                style: TextStyle(
                  fontSize: 12.sp,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildViewCount(StatusModel status) {
    return Row(
      children: [
        Icon(Icons.remove_red_eye_outlined, size: 18.w, color: Colors.white70),
        SizedBox(width: 6.w),
        Text(
          '${status.viewCount}',
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildArrowButton({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36.w,
        alignment: Alignment.center,
        child: Icon(icon, color: Colors.white54, size: 32.w),
      ),
    );
  }

  Widget _buildTextFallback(StatusModel status, AppColorScheme colors) {
    return Container(
      color: Colors.black,
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 32.w),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (status.topFan != null) ...[
            Icon(Icons.emoji_events, size: 48.w, color: AppColors.warning),
            SizedBox(height: 16.h),
            Text(
              status.topFan!.name,
              style: TextStyle(
                fontSize: 24.sp,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8.h),
            Text(
              '#${status.topFan!.rank} Top Fan',
              style: TextStyle(
                fontSize: 16.sp,
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ] else ...[
            Text(
              status.content,
              style: TextStyle(
                fontSize: 20.sp,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDefaultAvatar() {
    return Container(
      color: Colors.grey[800],
      child: Icon(
        Icons.radio_button_checked,
        size: 24.w,
        color: Colors.white54,
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String _resolveMinioUrl(String path) {
    return ApiEndpoints.minioImageUrl(path);
  }
}
