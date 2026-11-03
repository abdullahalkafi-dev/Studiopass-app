import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/widgets/app_states.dart';
import 'package:studiopass/core/models/status_model.dart';
import '../controllers/status_controller.dart';
import 'status_viewer_screen.dart';

class StatusListScreen extends GetView<StatusController> {
  const StatusListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    // Ensure controller is initialized
    if (!Get.isRegistered<StatusController>()) {
      Get.lazyPut<StatusController>(() => StatusController());
    }

    // Fetch feed on first build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (controller.stationStatuses.isEmpty && !controller.isLoading.value) {
        controller.fetchFeed();
      }
    });

    return Scaffold(
      backgroundColor: colors.background,
      body: Column(
        children: [
          // Header
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
            child: Text(
              'Status',
              style: TextStyle(
                fontSize: 20.sp,
                fontWeight: FontWeight.bold,
                color: colors.textPrimary,
              ),
            ),
          ),
          Divider(height: 1, color: colors.divider),
          // Status list
          Expanded(
            child: Obx(() {
              return StateView(
                state: controller.feedState.value,
                hasContent: controller.stationStatuses.isNotEmpty,
                skeleton: AppSkeletons.status(),
                errorMessage: controller.feedError.value,
                onRetry: () => controller.fetchFeed(),
                empty: _buildEmptyFeed(context, colors),
                content: RefreshIndicator(
                onRefresh: () => controller.fetchFeed(),
                color: AppColors.primary,
                child: controller.stationStatuses.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          SizedBox(height: MediaQuery.of(context).size.height * 0.25),
                          Column(
                            children: [
                              Icon(Icons.radio_button_checked, size: 48.w, color: colors.textSecondary),
                              SizedBox(height: 12.h),
                              Text(
                                'No status updates',
                                style: TextStyle(
                                  fontSize: 16.sp,
                                  fontWeight: FontWeight.w600,
                                  color: colors.textPrimary,
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Text(
                                'Pull down to refresh',
                                style: TextStyle(
                                  fontSize: 13.sp,
                                  color: colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      )
                    : ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.symmetric(vertical: 8.h),
                        itemCount: controller.stationStatuses.length,
                        itemBuilder: (context, index) {
                          final stationStatus = controller.stationStatuses[index];
                          return _buildStationItem(context, colors, stationStatus, index);
                        },
                      ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  /// Loaded fine, nobody has posted: pull-to-refresh still works on this screen.
  Widget _buildEmptyFeed(BuildContext context, AppColorScheme colors) {
    return RefreshIndicator(
      onRefresh: () => controller.fetchFeed(),
      color: AppColors.primary,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.2),
          const EmptyState(
            icon: Icons.radio_button_checked,
            title: 'No status updates',
            subtitle: 'Follow stations to see their updates here. Pull down to refresh.',
          ),
        ],
      ),
    );
  }

  Widget _buildStationItem(
    BuildContext context,
    AppColorScheme colors,
    StationWithStatuses stationStatus,
    int index,
  ) {
    final station = stationStatus.station;
    final latestStatus = stationStatus.latestStatus;
    final timeStr = latestStatus != null ? _formatTime(latestStatus.createdAt) : '';

    // Viewed vs Unviewed ring distinction:
    // If ANY status is unviewed -> active colored ring
    // If ALL statuses viewed -> subtle grey ring
    final hasUnviewed = stationStatus.hasUnviewed;
    final ringColor = hasUnviewed
        ? (station.isActive ? AppColors.primary : AppColors.warning)
        : colors.textSecondary.withValues(alpha: 0.35);

    final isLatestVideo = latestStatus?.isVideo ?? false;
    final previewImage = (latestStatus?.thumbnail != null && latestStatus!.thumbnail!.isNotEmpty)
        ? latestStatus.thumbnail!
        : (latestStatus != null && latestStatus.hasMedia && !latestStatus.isVideo && latestStatus.media != null && latestStatus.media!.isNotEmpty)
            ? latestStatus.media!
            : (station.logo != null && station.logo!.isNotEmpty ? station.logo! : null);

    return GestureDetector(
      onTap: () {
        controller.selectStation(index);
        Get.to(
          () => const StatusViewerScreen(),
          transition: Transition.fadeIn,
          duration: const Duration(milliseconds: 200),
        );
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
        child: Row(
          children: [
            // Avatar with ring and video badge
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 64.w,
                  height: 64.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: ringColor, width: 3.w),
                  ),
                  child: ClipOval(
                    child: previewImage != null
                        ? CachedNetworkImage(
                            imageUrl: _resolveMinioUrl(previewImage),
                            fit: BoxFit.cover,
                            memCacheWidth: (64.w * MediaQuery.of(context).devicePixelRatio).round(),
                            errorWidget: (context, url, error) => _buildDefaultAvatar(colors),
                          )
                        : _buildDefaultAvatar(colors),
                  ),
                ),
                if (isLatestVideo)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: EdgeInsets.all(3.w),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5.w),
                      ),
                      child: Icon(Icons.play_arrow, size: 12.w, color: Colors.white),
                    ),
                  ),
              ],
            ),
            SizedBox(width: 14.w),
            // Name and time
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          station.name,
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w600,
                            color: colors.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (station.isActive) ...[
                        SizedBox(width: 6.w),
                        Icon(Icons.verified, size: 18.w, color: AppColors.primary),
                      ],
                    ],
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    'Today, $timeStr',
                    style: TextStyle(
                      fontSize: 13.sp,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            // Status count indicator
            if (stationStatus.statuses.length > 1)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  '${stationStatus.statuses.length}',
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDefaultAvatar(AppColorScheme colors) {
    return Container(
      color: colors.surface,
      child: Icon(
        Icons.radio_button_checked,
        size: 32.w,
        color: colors.textSecondary,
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
