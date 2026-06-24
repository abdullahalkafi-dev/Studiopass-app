import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/features/home/controllers/home_controller.dart';
import 'package:studiopass/features/chat/controllers/chat_controller.dart';
import 'home_header.dart';
import 'home_search_bar.dart';
import 'home_categories.dart';
import 'home_banner.dart';
import 'favourites_section.dart';
import 'package:get/get.dart';
import 'stations_section.dart';

class DashboardContent extends GetView<HomeController> {
  const DashboardContent({super.key});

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
        await controller.fetchRadios();
        await controller.fetchTVs();
        await controller.fetchChannels();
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
              padding: EdgeInsets.fromLTRB(10.w, 40.h, 10.w, 8.h),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(30.r),
                  bottomRight: Radius.circular(30.r),
                ),
              ),
              child: Column(
                children: [
                  const HomeHeader(),
                  SizedBox(height: 10.h),
                  const HomeSearchBar(),
                ],
              ),
            ),

            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 10.h),
                  const HomeCategories(),
                  SizedBox(height: 10.h),
                  const HomeBanner(),
                  SizedBox(height: 10.h),
                  Obx(() => _buildTabContent(context)),
                  SizedBox(height: 100.h), // Extra space for bottom nav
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
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.radioList.isEmpty) {
          return Center(
            child: Text(
              "No Radios found",
              style: TextStyle(color: colors.textPrimary),
            ),
          );
        }

        final followedRadios = controller.followedStations;
        return Column(
          children: [
            if (followedRadios.isNotEmpty) ...[
              FavouritesSection(items: followedRadios),
              SizedBox(height: 10.h),
            ],
            StationsSection(
              title: 'Radio Stations',
              stations: controller.radioList,
              onFollowTap: (id) => controller.toggleFollow(id),
              onMessageTap: _openStationChat,
            ),
          ],
        );
      case 1: // TVs
        if (controller.isLoadingTVs.value) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.tvList.isEmpty) {
          return Center(
            child: Text("No TVs found", style: TextStyle(color: colors.textPrimary)),
          );
        }

        final followedTVs = controller.followedStations;
        return Column(
          children: [
            if (followedTVs.isNotEmpty) ...[
              FavouritesSection(items: followedTVs),
              SizedBox(height: 10.h),
            ],
            StationsSection(
              title: 'TV Stations',
              stations: controller.tvList,
              onFollowTap: (id) => controller.toggleFollow(id),
              onMessageTap: _openStationChat,
            ),
          ],
        );
      case 2: // Channels
        if (controller.isLoadingChannels.value) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.channelsList.isEmpty) {
          return Center(
            child: Text(
              "No channels found",
              style: TextStyle(color: colors.textPrimary),
            ),
          );
        }

        final followedChannels = controller.followedStations;
        return Column(
          children: [
            if (followedChannels.isNotEmpty) ...[
              FavouritesSection(items: followedChannels),
              SizedBox(height: 10.h),
            ],
            StationsSection(
              title: 'Channels',
              stations: controller.channelsList,
              onFollowTap: (id) => controller.toggleFollow(id),
              onMessageTap: _openStationChat,
            ),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }
}
