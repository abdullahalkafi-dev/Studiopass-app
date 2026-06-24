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
    final station = Get.arguments as StationModel;
    final colors = AppColorScheme.of(context);
    final homeController = Get.find<HomeController>();

    // Find the live version of this station from the controller lists
    StationModel liveStation = station;
    for (final list in [
      homeController.radioList,
      homeController.tvList,
      homeController.channelsList,
    ]) {
      final idx = list.indexWhere((s) => s.id == station.id);
      if (idx != -1) {
        liveStation = list[idx];
        break;
      }
    }

    final logoUrl = ProfileController.resolveAvatarUrl(liveStation.logo);
    final coverUrl = ProfileController.resolveAvatarUrl(liveStation.coverImage);
    final categoryLabel =
        liveStation.category[0].toUpperCase() +
        liveStation.category.substring(1);

    return Scaffold(
      backgroundColor: colors.background,
      body: RefreshIndicator(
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
              expandedHeight: 220.h,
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
                background: coverUrl.isNotEmpty
                    ? Image.network(
                        coverUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            _buildCoverPlaceholder(colors),
                      )
                    : _buildCoverPlaceholder(colors),
              ),
            ),

            // ─── Station Info ───
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Logo overlapping cover + Name + Description
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20.w),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Logo (overlapping cover)
                        Transform.translate(
                          offset: Offset(0, -36.w),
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
                                  color: Colors.black.withOpacity(0.3),
                                  blurRadius: 8,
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
                                        (
                                          context,
                                          error,
                                          stackTrace,
                                        ) => Icon(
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
                        // Name + Description (shifted up to align with logo)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(top: 28.w),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        liveStation.name,
                                        style: TextStyle(
                                          color: colors.textPrimary,
                                          fontSize: 20.sp,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (liveStation.isVerified) ...[
                                      SizedBox(width: 6.w),
                                      Icon(
                                        Icons.verified,
                                        color: AppColors.primary,
                                        size: 18.sp,
                                      ),
                                    ],
                                  ],
                                ),
                                if (liveStation.description !=
                                        null &&
                                    liveStation
                                        .description!
                                        .isNotEmpty) ...[
                                  SizedBox(height: 4.h),
                                  Text(
                                    liveStation.description!,
                                    style: TextStyle(
                                      color: colors.textSecondary,
                                      fontSize: 13.sp,
                                    ),
                                    maxLines: 2,
                                    overflow:
                                        TextOverflow.ellipsis,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Shift content up to account for logo overlap
                  SizedBox(height: -28.w),

                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Country + Category (separate lines)
                        if (liveStation.countryName != null) ...[
                          Row(
                            children: [
                              Icon(
                                Icons.location_on_outlined,
                                color: colors.textSecondary,
                                size: 16.sp,
                              ),
                              SizedBox(width: 4.w),
                              Text(
                                liveStation.countryName!,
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
                            // Follow button (right-aligned)
                            GestureDetector(
                              onTap: () => homeController
                                  .toggleFollow(liveStation.id),
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 24.w,
                                  vertical: 8.h,
                                ),
                                decoration: BoxDecoration(
                                  color: liveStation.isFollowing
                                      ? AppColors.primary
                                      : Colors.transparent,
                                  border: Border.all(
                                    color: liveStation.isFollowing
                                        ? AppColors.primary
                                        : colors.textSecondary,
                                    width: 1.5,
                                  ),
                                  borderRadius:
                                      BorderRadius.circular(8.r),
                                ),
                                child: Text(
                                  liveStation.isFollowing
                                      ? 'Followed'
                                      : 'Follow',
                                  style: TextStyle(
                                    color: liveStation.isFollowing
                                        ? Colors.white
                                        : colors.textPrimary,
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        SizedBox(height: 20.h),

                        // ─── Followers + Message (single box with divider) ───
                        Container(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: colors.border,
                              width: 1,
                            ),
                            borderRadius: BorderRadius.circular(
                              12.r,
                            ),
                          ),
                          child: IntrinsicHeight(
                            child: Row(
                              children: [
                                // Followers
                                Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(
                                      vertical: 14.h,
                                    ),
                                    child: Column(
                                      children: [
                                        Text(
                                          _formatCount(
                                            liveStation
                                                .followersCount,
                                          ),
                                          style: TextStyle(
                                            color:
                                                colors.textPrimary,
                                            fontSize: 22.sp,
                                            fontWeight:
                                                FontWeight.bold,
                                          ),
                                        ),
                                        SizedBox(height: 2.h),
                                        Text(
                                          'Followers',
                                          style: TextStyle(
                                            color: colors
                                                .textSecondary,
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
                                          EdgeInsets.symmetric(
                                            vertical: 14.h,
                                          ),
                                      child: Icon(
                                        Icons
                                            .chat_bubble_outline,
                                        color:
                                            colors.textPrimary,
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
                        if (liveStation.isLive) ...[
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
                              borderRadius:
                                  BorderRadius.circular(12.r),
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
                        if (liveStation.description !=
                                null &&
                            liveStation
                                .description!
                                .isNotEmpty) ...[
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
                              borderRadius:
                                  BorderRadius.circular(12.r),
                            ),
                            child: Text(
                              liveStation.description!,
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
