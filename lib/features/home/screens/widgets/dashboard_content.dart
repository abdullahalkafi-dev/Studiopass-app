import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/features/home/controllers/home_controller.dart';
import 'package:studiopass/features/chat/controllers/chat_controller.dart';
import 'package:studiopass/core/models/station_model.dart';
import 'package:studiopass/features/channel_poll/screens/channel_poll_list_screen.dart';
import 'package:studiopass/features/challenge/screens/challenge_list_screen.dart';
import 'home_header.dart';
import 'home_search_bar.dart';
import 'home_categories.dart';
import 'package:get/get.dart';
import 'stations_section.dart';

class DashboardContent extends GetView<HomeController> {
  const DashboardContent({super.key});

  void _handleStationAction(StationModel station) {
    if (station.category == 'channel') {
      if (station.channelType == 'polls') {
        Get.to(() => ChannelPollListScreen(
              stationId: station.id,
              stationName: station.name,
            ));
        return;
      }
      if (station.channelType == 'challenges') {
        Get.to(() => ChallengeListScreen(
              stationId: station.id,
              stationName: station.name,
            ));
        return;
      }
    }
    _openStationChat(station);
  }

  void _openStationChat(dynamic station) {
    final chatController = Get.find<ChatController>();
    chatController.openStationChat(
      station.id,
      station.name,
      station.logo,
      station.isVerified,
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([
          controller.fetchRadios(),
          controller.fetchTVs(),
          controller.fetchChannels(),
        ]);
      },
      color: AppColors.primary,
      backgroundColor: AppColorScheme.of(context).surface,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Blue Header Section
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(20.r),
                  bottomRight: Radius.circular(20.r),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(14.w, 4.h, 14.w, 10.h),
                  child: Column(
                    children: [
                      const HomeHeader(),
                      SizedBox(height: 8.h),
                      const HomeSearchBar(),
                    ],
                  ),
                ),
              ),
            ),

            Padding(
              padding: EdgeInsets.symmetric(horizontal: 14.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 8.h),
                  const HomeCategories(),
                  SizedBox(height: 8.h),
                  Obx(() => _buildTabContent(context)),
                  SizedBox(height: 90.h), // Extra space for bottom nav
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabContent(BuildContext context) {
    final colors = AppColorScheme.of(context);

    switch (controller.selectedCategoryIndex.value) {
      case 0: // Radios
        if (controller.isLoadingRadios.value) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32.0),
              child: CircularProgressIndicator(),
            ),
          );
        }
        if (controller.radioList.isEmpty) {
          return Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 40.h),
              child: Text(
                "No Radios found",
                style: TextStyle(color: colors.textPrimary),
              ),
            ),
          );
        }

        return StationsSection(
          stations: controller.radioList,
          onFollowTap: (id) => controller.toggleFollow(id),
          onMessageTap: _handleStationAction,
        );

      case 1: // TVs
        if (controller.isLoadingTVs.value) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32.0),
              child: CircularProgressIndicator(),
            ),
          );
        }
        if (controller.tvList.isEmpty) {
          return Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 40.h),
              child: Text(
                "No TVs found",
                style: TextStyle(color: colors.textPrimary),
              ),
            ),
          );
        }

        return StationsSection(
          stations: controller.tvList,
          onFollowTap: (id) => controller.toggleFollow(id),
          onMessageTap: _handleStationAction,
        );

      case 2: // Channels
        if (controller.isLoadingChannels.value) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32.0),
              child: CircularProgressIndicator(),
            ),
          );
        }
        if (controller.channelsList.isEmpty) {
          return Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 40.h),
              child: Text(
                "No channels found",
                style: TextStyle(color: colors.textPrimary),
              ),
            ),
          );
        }

        return StationsSection(
          stations: controller.channelsList,
          onFollowTap: (id) => controller.toggleFollow(id),
          onMessageTap: _handleStationAction,
        );

      case 3: // Followed (All categories combined)
        final isAnyLoading = controller.isLoadingRadios.value ||
            controller.isLoadingTVs.value ||
            controller.isLoadingChannels.value;
        if (isAnyLoading && controller.allFollowedStations.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32.0),
              child: CircularProgressIndicator(),
            ),
          );
        }
        final followed = controller.allFollowedStations;
        if (followed.isEmpty) {
          return Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 40.h, horizontal: 20.w),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.favorite_border,
                    size: 48.sp,
                    color: colors.textSecondary.withOpacity(0.4),
                  ),
                  SizedBox(height: 12.h),
                  Text(
                    "No followed stations yet",
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    "Follow your favorite Radio, TV, or Channels to access them quickly here.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: colors.textSecondary,
                      fontSize: 13.sp,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return StationsSection(
          stations: followed,
          showTypeBadge: true,
          onFollowTap: (id) => controller.toggleFollow(id),
          onMessageTap: _handleStationAction,
        );

      default:
        return const SizedBox.shrink();
    }
  }
}
