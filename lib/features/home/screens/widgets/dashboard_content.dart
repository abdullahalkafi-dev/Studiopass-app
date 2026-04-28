import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/features/home/controllers/home_controller.dart';
import 'home_header.dart';
import 'home_search_bar.dart';
import 'home_categories.dart';
import 'home_banner.dart';
import 'favourites_section.dart';
import 'package:get/get.dart';
import 'stations_section.dart';

class DashboardContent extends GetView<HomeController> {
  const DashboardContent({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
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
                Obx(() => _buildTabContent()),
                SizedBox(height: 100.h), // Extra space for bottom nav
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabContent() {
    switch (controller.selectedCategoryIndex.value) {
      case 0: // Radios
        if (controller.isLoadingRadios.value) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.radioList.isEmpty) {
          return const Center(
            child: Text(
              "No Radios found",
              style: TextStyle(color: Colors.white),
            ),
          );
        }

        return Column(
          children: [
            FavouritesSection(items: controller.radioList.take(3).toList()),
            SizedBox(height: 10.h),
            StationsSection(
              title: 'Radio Stations',
              stations: controller.radioList,
            ),
          ],
        );
      case 1: // TVs
        if (controller.isLoadingTVs.value) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.tvList.isEmpty) {
          return const Center(
            child: Text("No TVs found", style: TextStyle(color: Colors.white)),
          );
        }

        return Column(
          children: [
            FavouritesSection(items: controller.tvList.take(3).toList()),
            SizedBox(height: 20.h),
            StationsSection(title: 'TV Stations', stations: controller.tvList),
          ],
        );
      case 2: // Channels
        if (controller.isLoadingChannels.value) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.channelsList.isEmpty) {
          return const Center(
            child: Text(
              "No channels found",
              style: TextStyle(color: Colors.white),
            ),
          );
        }

        return Column(
          children: [
            FavouritesSection(items: controller.channelsList.take(3).toList()),
            SizedBox(height: 10.h),
            StationsSection(
              title: 'Channels',
              stations: controller.channelsList,
            ),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }
}
