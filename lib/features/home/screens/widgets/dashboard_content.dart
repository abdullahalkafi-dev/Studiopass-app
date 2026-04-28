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
            padding: EdgeInsets.symmetric(horizontal: 20.w),
            child: Obx(
              () => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 20.h),
                  HomeCategories(),
                  SizedBox(height: 20.h),
                  const HomeBanner(),
                  SizedBox(height: 24.h),
                  _buildTabContent(),
                  SizedBox(height: 100.h), // Extra space for bottom nav
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabContent() {
    switch (controller.selectedCategoryIndex.value) {
      case 0: // Radios
        return Column(
          children: [
            const FavouritesSection(
              items: [
                {
                  'logoUrl': 'https://i.ibb.co/hM0JpP9/simba-logo.png',
                  'bgColor': 'yellow',
                },
                {
                  'logoUrl': 'https://i.ibb.co/6P0S9N7/cbs-logo.png',
                  'bgColor': 'white',
                },
                {
                  'logoUrl': 'https://i.ibb.co/9v8X8kL/90-6-logo.png',
                  'bgColor': 'white',
                },
              ],
            ),
            SizedBox(height: 24.h),
            const StationsSection(
              title: 'Radio Stations',
              stations: [
                {
                  'title': 'RADIO SIMBA',
                  'subtitle': 'Morning Breakfast',
                  'likes': '54k',
                  'logoBg': Color(0xFFFFEB3B),
                  'logoUrl': 'https://i.ibb.co/hM0JpP9/simba-logo.png',
                },
                {
                  'title': 'CBS',
                  'subtitle': 'CBS Mix',
                  'likes': '40.1k',
                  'logoBg': Colors.white,
                  'logoUrl': 'https://i.ibb.co/6P0S9N7/cbs-logo.png',
                },
              ],
            ),
          ],
        );
      case 1: // TVs
        return Column(
          children: [
            const FavouritesSection(
              items: [
                {
                  'logoUrl': 'https://i.ibb.co/LkhM8wX/ntv-logo.png',
                  'bgColor': 'white',
                },
                {
                  'logoUrl': 'https://i.ibb.co/6P0S9N7/cbs-logo.png',
                  'bgColor': 'white',
                },
                {
                  'logoUrl': 'https://i.ibb.co/nC1R7S7/44-logo.png',
                  'bgColor': 'white',
                },
              ],
            ),
            SizedBox(height: 24.h),
            const StationsSection(
              title: 'TV Stations',
              stations: [
                {
                  'title': 'NTV',
                  'subtitle': 'News at 1',
                  'likes': '24k',
                  'logoBg': Colors.white,
                  'logoUrl': 'https://i.ibb.co/LkhM8wX/ntv-logo.png',
                },
                {
                  'title': 'KBS',
                  'subtitle': 'Movies',
                  'likes': '67k',
                  'logoBg': Colors.white,
                  'logoUrl': 'https://i.ibb.co/6P0S9N7/cbs-logo.png',
                },
              ],
            ),
          ],
        );
      case 2: // Channels
        return Column(
          children: [
            const FavouritesSection(
              items: [
                {
                  'logoUrl': 'https://i.pravatar.cc/150?u=1',
                  'bgColor': 'white',
                  'padding': 'none',
                  'fit': 'cover',
                },
                {
                  'logoUrl': 'https://i.pravatar.cc/150?u=2',
                  'bgColor': 'white',
                  'padding': 'none',
                  'fit': 'cover',
                },
                {
                  'logoUrl': 'https://i.pravatar.cc/150?u=3',
                  'bgColor': 'white',
                  'padding': 'none',
                  'fit': 'cover',
                },
              ],
            ),
            SizedBox(height: 24.h),
            const StationsSection(
              title: 'Channels',
              stations: [
                {
                  'title': 'Mc Kuswewe',
                  'subtitle': 'Life of the party',
                  'likes': '22.9k',
                  'logoBg': Colors.white,
                  'logoUrl': 'https://i.pravatar.cc/150?u=1',
                  'isPerson': true,
                },
                {
                  'title': 'JK Awards',
                  'subtitle': 'poll/vote',
                  'likes': '33.8k',
                  'logoBg': Colors.white,
                  'logoUrl': 'https://i.ibb.co/mF8Zq9m/best-award.png',
                  'actionText': 'Vote',
                },
              ],
            ),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }
}
