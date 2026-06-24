import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/models/station_model.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';
import 'package:studiopass/features/home/controllers/home_controller.dart';

class StationDetailScreen extends StatelessWidget {
  const StationDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final initialStation = Get.arguments as StationModel;
    final colors = AppColorScheme.of(context);
    final homeController = Get.find<HomeController>();

    return Scaffold(
      backgroundColor: colors.background,
      body: Obx(() {
        // Find live version from controller lists
        StationModel station = initialStation;
        for (final list in [
          homeController.radioList,
          homeController.tvList,
          homeController.channelsList,
        ]) {
          final idx = list.indexWhere((s) => s.id == initialStation.id);
          if (idx != -1) {
            station = list[idx];
            break;
          }
        }

        final logoUrl = ProfileController.resolveAvatarUrl(station.logo);
        final coverUrl = ProfileController.resolveAvatarUrl(station.coverImage);
        final categoryLabel =
            station.category[0].toUpperCase() + station.category.substring(1);

        return RefreshIndicator(
          onRefresh: () async {
            await homeController.fetchRadios();
            await homeController.fetchTVs();
            await homeController.fetchChannels();
          },
          color: AppColors.primary,
          backgroundColor: colors.surface,
          child: CustomScrollView(
            slivers: [
              // ─── Cover Image + Back Button ───
              SliverAppBar(
                expandedHeight: 240.h,
                pinned: false,
                backgroundColor: colors.background,
                leading: GestureDetector(
                  onTap: () => Get.back(),
                  child: Container(
                    margin: EdgeInsets.all(8.w),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.4),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_back,
                      color: Colors.white,
                      size: 20.sp,
                    ),
                  ),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  background: GestureDetector(
                    onTap: coverUrl.isNotEmpty
                        ? () => _showFullscreenImage(context, coverUrl)
                        : null,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Cover image
                        coverUrl.isNotEmpty
                            ? Image.network(
                                coverUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    _buildCoverPlaceholder(colors),
                              )
                            : _buildCoverPlaceholder(colors),
                        // Gradient overlay at bottom
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          height: 80.h,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  colors.background,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // ─── Station Info ───
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Logo + Name + Description
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20.w),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Logo (with negative margin to overlap cover)
                          Transform.translate(
                            offset: Offset(0, -40.w),
                            child: Container(
                              width: 80.w,
                              height: 80.w,
                              decoration: BoxDecoration(
                                color: colors.surface,
                                borderRadius: BorderRadius.circular(16.r),
                                border: Border.all(
                                  color: colors.border,
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.4),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: logoUrl.isNotEmpty
                                  ? Image.network(
                                      logoUrl,
                                      fit: BoxFit.contain,
                                      errorBuilder:
                                          (context, error, stackTrace) =>
                                              Icon(
                                                Icons.radio,
                                                color: colors.textSecondary,
                                                size: 36.sp,
                                              ),
                                    )
                                  : Icon(
                                      Icons.radio,
                                      color: colors.textSecondary,
                                      size: 36.sp,
                                    ),
                            ),
                          ),
                          SizedBox(width: 14.w),
                          // Name + Description
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(top: 20.w),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          station.name,
                                          style: TextStyle(
                                            color: colors.textPrimary,
                                            fontSize: 20.sp,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (station.isVerified) ...[
                                        SizedBox(width: 6.w),
                                        Icon(
                                          Icons.verified,
                                          color: AppColors.primary,
                                          size: 18.sp,
                                        ),
                                      ],
                                    ],
                                  ),
                                  if (station.description != null &&
                                      station.description!.isNotEmpty) ...[
                                    SizedBox(height: 4.h),
                                    Text(
                                      station.description!,
                                      style: TextStyle(
                                        color: colors.textSecondary,
                                        fontSize: 13.sp,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: 12.h),

                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20.w),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Country + Category + Follow button
                          if (station.countryName != null) ...[
                            Row(
                              children: [
                                Icon(
                                  Icons.location_on_outlined,
                                  color: colors.textSecondary,
                                  size: 16.sp,
                                ),
                                SizedBox(width: 4.w),
                                Text(
                                  station.countryName!,
                                  style: TextStyle(
                                    color: colors.textSecondary,
                                    fontSize: 13.sp,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 4.h),
                          ],
                          Row(
                            children: [
                              Icon(
                                Icons.person_outline,
                                color: colors.textSecondary,
                                size: 16.sp,
                              ),
                              SizedBox(width: 4.w),
                              Text(
                                '$categoryLabel Station',
                                style: TextStyle(
                                  color: colors.textSecondary,
                                  fontSize: 13.sp,
                                ),
                              ),
                              const Spacer(),
                              // Follow button
                              GestureDetector(
                                onTap: () =>
                                    homeController.toggleFollow(station.id),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 250),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 24.w,
                                    vertical: 8.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: station.isFollowing
                                        ? AppColors.primary
                                        : Colors.transparent,
                                    border: Border.all(
                                      color: station.isFollowing
                                          ? AppColors.primary
                                          : colors.textSecondary,
                                      width: 1.5,
                                    ),
                                    borderRadius: BorderRadius.circular(8.r),
                                  ),
                                  child: AnimatedDefaultTextStyle(
                                    duration: const Duration(milliseconds: 250),
                                    style: TextStyle(
                                      color: station.isFollowing
                                          ? Colors.white
                                          : colors.textPrimary,
                                      fontSize: 14.sp,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    child: Text(
                                      station.isFollowing
                                          ? 'Followed'
                                          : 'Follow',
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          SizedBox(height: 20.h),

                          // ─── Followers + Message ───
                          Container(
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: colors.border,
                                width: 1,
                              ),
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                            child: IntrinsicHeight(
                              child: Row(
                                children: [
                                  // Followers
                                  Expanded(
                                    child: Padding(
                                      padding:
                                          EdgeInsets.symmetric(vertical: 14.h),
                                      child: Column(
                                        children: [
                                          Text(
                                            _formatCount(
                                                station.followersCount),
                                            style: TextStyle(
                                              color: colors.textPrimary,
                                              fontSize: 22.sp,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          SizedBox(height: 2.h),
                                          Text(
                                            'Followers',
                                            style: TextStyle(
                                              color: colors.textSecondary,
                                              fontSize: 13.sp,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  // Divider
                                  Container(
                                    width: 1,
                                    color: colors.border,
                                  ),
                                  // Message icon
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () {
                                        // TODO: Navigate to messaging
                                      },
                                      child: Padding(
                                        padding:
                                            EdgeInsets.symmetric(vertical: 14.h),
                                        child: Icon(
                                          Icons.chat_bubble_outline,
                                          color: colors.textPrimary,
                                          size: 28.sp,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          SizedBox(height: 24.h),

                          // ─── ON AIR Section (if live) ───
                          if (station.isLive) ...[
                            Row(
                              children: [
                                Text(
                                  'ON AIR',
                                  style: TextStyle(
                                    color: colors.textPrimary,
                                    fontSize: 18.sp,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Icon(
                                  Icons.wifi,
                                  color: AppColors.primary,
                                  size: 20.sp,
                                ),
                              ],
                            ),
                            SizedBox(height: 12.h),
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.all(14.w),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: colors.border,
                                  width: 1,
                                ),
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              child: Text(
                                'Live now',
                                style: TextStyle(
                                  color: colors.textPrimary,
                                  fontSize: 15.sp,
                                ),
                              ),
                            ),
                            SizedBox(height: 24.h),
                          ],

                          // ─── About Us Section (conditional) ───
                          if (station.description != null &&
                              station.description!.isNotEmpty) ...[
                            Row(
                              children: [
                                Text(
                                  'About Us',
                                  style: TextStyle(
                                    color: colors.textPrimary,
                                    fontSize: 18.sp,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Icon(
                                  Icons.person_outline,
                                  color: AppColors.primary,
                                  size: 20.sp,
                                ),
                              ],
                            ),
                            SizedBox(height: 12.h),
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.all(16.w),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: colors.border,
                                  width: 1,
                                ),
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              child: Text(
                                station.description!,
                                style: TextStyle(
                                  color: colors.textPrimary,
                                  fontSize: 14.sp,
                                  height: 1.6,
                                ),
                              ),
                            ),
                            SizedBox(height: 40.h),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  void _showFullscreenImage(BuildContext context, String imageUrl) {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black87,
        pageBuilder: (context, animation, secondaryAnimation) {
          return GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: Stack(
                children: [
                  // Centered image with pinch-to-zoom
                  Center(
                    child: InteractiveViewer(
                      minScale: 0.5,
                      maxScale: 4.0,
                      child: Image.network(
                        imageUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(
                          Icons.broken_image,
                          color: Colors.white54,
                          size: 64,
                        ),
                      ),
                    ),
                  ),
                  // Close button
                  Positioned(
                    top: MediaQuery.of(context).padding.top + 16,
                    left: 16,
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 250),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  Widget _buildCoverPlaceholder(AppColorScheme colors) {
    return Container(
      color: colors.surface,
      child: Center(
        child: Icon(
          Icons.radio,
          color: colors.textSecondary,
          size: 48.sp,
        ),
      ),
    );
  }

  String _formatCount(int count) {
    if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}k';
    }
    return count.toString();
  }
}
