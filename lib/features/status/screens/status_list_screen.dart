import 'package:studiopass/core/utils/app_time.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/widgets/app_states.dart';
import 'package:studiopass/core/widgets/va_background.dart';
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

    // VA1: big title on the gradient page, a "Latest" strip of preview tiles, then row cards
    return Scaffold(
      backgroundColor: Colors.transparent, // VA1: MainScreen paints the page background
      body: VaBackground(
        child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(18.w, 12.h, 16.w, 6.h),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Status',
                style: TextStyle(
                  fontSize: 28.sp,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                  color: colors.textPrimary,
                ),
              ),
            ),
          ),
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
                    : ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.only(bottom: 24.h),
                        children: [
                          _sectionLabel(colors, 'Latest', accent: true),
                          SizedBox(
                            height: 184.h,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding: EdgeInsets.symmetric(horizontal: 16.w),
                              itemCount: controller.stationStatuses.length,
                              separatorBuilder: (_, __) => SizedBox(width: 10.w),
                              itemBuilder: (context, index) =>
                                  _buildLatestTile(context, colors, controller.stationStatuses[index], index),
                            ),
                          ),
                          SizedBox(height: 8.h),
                          _sectionLabel(colors, 'Recent updates'),
                          for (var i = 0; i < controller.stationStatuses.length; i++)
                            Padding(
                              padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 10.h),
                              child: _buildStationItem(context, colors, controller.stationStatuses[i], i),
                            ),
                        ],
                      ),
                ),
              );
            }),
          ),
        ],
      ),
      ),
    );
  }

  Widget _sectionLabel(AppColorScheme colors, String text, {bool accent = false}) {
    return Padding(
      padding: EdgeInsets.fromLTRB(18.w, 10.h, 16.w, 10.h),
      child: Row(
        children: [
          if (accent) ...[
            Container(
              width: 4.w,
              height: 20.h,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFFF911D), Color(0xFFFF316C)],
                ),
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
            SizedBox(width: 10.w),
          ],
          Text(
            text,
            style: accent
                ? TextStyle(fontSize: 19.sp, fontWeight: FontWeight.w700, color: colors.textPrimary)
                : TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w500, color: colors.textSecondary),
          ),
        ],
      ),
    );
  }

  void _open(int index) {
    controller.selectStation(index);
    Get.to(
      () => const StatusViewerScreen(),
      transition: Transition.fadeIn,
      duration: const Duration(milliseconds: 200),
    );
  }

  /// VA1 "Latest" tile: the status picture (or its text on a dark-blue card), the station logo
  /// in a ring at the top, and the name and time at the bottom.
  Widget _buildLatestTile(BuildContext context, AppColorScheme colors, StationWithStatuses item, int index) {
    final latest = item.latestStatus;
    final picture = (latest?.thumbnail != null && latest!.thumbnail!.isNotEmpty)
        ? latest.thumbnail!
        : (latest != null && latest.hasMedia && !latest.isVideo && (latest.media ?? '').isNotEmpty)
            ? latest.media!
            : null;
    final logo = item.station.logo;
    return GestureDetector(
      onTap: () => _open(index),
      child: Container(
        width: 128.w,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17.r),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0B1E4F), Color(0xFF1B3A9A)],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (picture != null)
              CachedNetworkImage(
                imageUrl: _resolveMinioUrl(picture),
                fit: BoxFit.cover,
                memCacheWidth: (128.w * MediaQuery.of(context).devicePixelRatio).round(),
                errorWidget: (context, url, error) => const SizedBox.shrink(),
              )
            else
              Padding(
                padding: EdgeInsets.fromLTRB(12.w, 56.h, 12.w, 52.h),
                child: Text(
                  latest?.content ?? '',
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white, fontSize: 13.sp, fontWeight: FontWeight.w600, height: 1.25),
                ),
              ),
            // Dark fade at the bottom so the name stays readable
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00000000), Color(0x00000000), Color(0xB3000000)],
                  stops: [0.0, 0.55, 1.0],
                ),
              ),
            ),
            Positioned(
              top: 10.h,
              left: 10.w,
              child: Container(
                width: 40.r,
                height: 40.r,
                padding: EdgeInsets.all(2.r),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: item.hasUnviewed
                      ? const LinearGradient(colors: [Color(0xFFFF911D), Color(0xFFFF316C)])
                      : null,
                  color: item.hasUnviewed ? null : Colors.white54,
                ),
                child: Container(
                  padding: EdgeInsets.all(1.5.r),
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                  child: ClipOval(
                    child: logo != null && logo.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: _resolveMinioUrl(logo),
                            fit: BoxFit.cover,
                            errorWidget: (context, url, error) => _buildDefaultAvatar(colors),
                          )
                        : _buildDefaultAvatar(colors),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 12.w,
              right: 10.w,
              bottom: 10.h,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item.station.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white, fontSize: 14.sp, fontWeight: FontWeight.w700),
                  ),
                  if (latest != null)
                    Text(
                      formatDayTime(latest.createdAt),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 11.5.sp),
                    ),
                ],
              ),
            ),
          ],
        ),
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
    final timeStr = latestStatus != null ? formatDayTime(latestStatus.createdAt) : '';

    // Viewed vs Unviewed ring distinction:
    // If ANY status is unviewed -> active colored ring
    // If ALL statuses viewed -> subtle grey ring
    // VA1: orange-pink ring while something is unseen, grey once all are seen (client design)
    final hasUnviewed = stationStatus.hasUnviewed;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final isLatestVideo = latestStatus?.isVideo ?? false;
    final previewImage = (latestStatus?.thumbnail != null && latestStatus!.thumbnail!.isNotEmpty)
        ? latestStatus.thumbnail!
        : (latestStatus != null && latestStatus.hasMedia && !latestStatus.isVideo && latestStatus.media != null && latestStatus.media!.isNotEmpty)
            ? latestStatus.media!
            : (station.logo != null && station.logo!.isNotEmpty ? station.logo! : null);

    return GestureDetector(
      onTap: () => _open(index),
      child: Container(
        padding: EdgeInsets.fromLTRB(12.w, 11.h, 14.w, 11.h),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(19.r),
          border: Border.all(color: colors.cardBorder),
          boxShadow: isDark
              ? null
              : const [BoxShadow(color: Color(0x0D0D4769), blurRadius: 18, offset: Offset(0, 5))],
        ),
        child: Row(
          children: [
            // Avatar with ring and video badge
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 58.w,
                  height: 58.w,
                  padding: EdgeInsets.all(2.5.w),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: hasUnviewed
                        ? const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFFF911D), Color(0xFFFF316C)],
                          )
                        : null,
                    color: hasUnviewed ? null : colors.textSecondary.withValues(alpha: 0.35),
                  ),
                  child: Container(
                    padding: EdgeInsets.all(2.w),
                    decoration: BoxDecoration(shape: BoxShape.circle, color: colors.cardBackground),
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
                    timeStr,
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

  String _resolveMinioUrl(String path) {
    return ApiEndpoints.minioImageUrl(path);
  }
}
