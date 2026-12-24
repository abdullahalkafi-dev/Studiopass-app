import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/widgets/app_states.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/core/widgets/broadcast_item_card.dart';
import 'package:studiopass/features/home/controllers/home_controller.dart';
import 'package:studiopass/features/chat/controllers/chat_controller.dart';
import 'package:studiopass/core/models/station_model.dart';
import 'package:studiopass/features/channel_poll/screens/channel_poll_list_screen.dart';
import 'package:studiopass/features/challenge/screens/challenge_list_screen.dart';
import 'package:studiopass/core/widgets/va_background.dart';
import 'home_header.dart';
import 'home_search_bar.dart';
import 'home_categories.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:studiopass/core/theme/app_theme.dart';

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
      station.isActive,
    );
  }

  @override
  Widget build(BuildContext context) {
    // VA1: content sits on the client's soft gradient page; no blue header block
    return VaBackground(
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SafeArea(
          bottom: false,
          child: Padding(
            // Client page padding is 4.5vw = 18 at his 400 px width
            padding: EdgeInsets.fromLTRB(18.w, 10.h, 18.w, 0),
            child: Column(
              children: [
                const HomeHeader(),
                SizedBox(height: 12.h),
                const HomeSearchBar(),
              ],
            ),
          ),
        ),

        Padding(
          // Client tab strip sits 4 px wider than the page padding (top11 margin -4px)
          padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 12.h),
          child: const HomeCategories(),
        ),

        // Horizontal Swipeable Category Pages
        Expanded(
          child: PageView(
            controller: controller.pageController,
            onPageChanged: (index) => controller.onCategoryPageChanged(index),
            children: [
              _buildStationList(
                context: context,
                state: controller.radioState,
                error: controller.radioError,
                stations: controller.radioList,
                emptyText: "No radio stations found",
                onRefresh: () => controller.fetchRadios(),
              ),
              _buildStationList(
                context: context,
                state: controller.tvState,
                error: controller.tvError,
                stations: controller.tvList,
                emptyText: "No TV stations found",
                onRefresh: () => controller.fetchTVs(),
              ),
              _buildStationList(
                context: context,
                state: controller.channelState,
                error: controller.channelError,
                stations: controller.channelsList,
                emptyText: "No channels found",
                onRefresh: () => controller.fetchChannels(),
              ),
              _buildFollowedTab(context),
            ],
          ),
        ),
      ],
    ),
    );
  }

  Widget _buildStationList({
    required BuildContext context,
    required Rx<LoadState> state,
    required Rxn<String> error,
    required RxList<StationModel> stations,
    required String emptyText,
    required Future<void> Function() onRefresh,
  }) {
    final colors = AppColorScheme.of(context);

    return Obx(() {
      return StateView(
        state: state.value,
        hasContent: stations.isNotEmpty,
        skeleton: AppSkeletons.stationList(),
        errorMessage: error.value,
        onRetry: () => onRefresh(),
        empty: RefreshIndicator(
          onRefresh: onRefresh,
          color: AppColors.primary,
          backgroundColor: colors.surface,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              SizedBox(height: 80.h),
              EmptyState(icon: LucideIcons.radio, title: emptyText),
            ],
          ),
        ),
        content: RefreshIndicator(
          onRefresh: onRefresh,
          color: AppColors.primary,
          backgroundColor: colors.surface,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(18.w, 0, 18.w, 90.h),
            itemCount: stations.length,
            separatorBuilder: (context, index) => SizedBox(height: 8.h),
            itemBuilder: (context, index) {
              final station = stations[index];
              return BroadcastItemCard(
                station: station,
                onTap: () => _handleStationAction(station),
                onDetailsTap: () => Get.toNamed(
                  AppRoutes.stationDetail,
                  arguments: station,
                ),
                onFollowTap: () => controller.toggleFollow(station.id),
                onMessageTap: () => _handleStationAction(station),
              );
            },
          ),
        ),
      );
    });
  }

  Widget _buildFollowedTab(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Obx(() {
      final loadingNow = controller.radioState.value == LoadState.loading ||
          controller.tvState.value == LoadState.loading ||
          controller.channelState.value == LoadState.loading;
      if (loadingNow && controller.allFollowedStations.isEmpty) {
        return AppSkeletons.stationList();
      }

      // Every list failed and nothing is known to be followed: an error, not "no favourites yet"
      final allFailed = controller.radioState.value == LoadState.error &&
          controller.tvState.value == LoadState.error &&
          controller.channelState.value == LoadState.error;
      if (allFailed && controller.allFollowedStations.isEmpty) {
        return ErrorState(onRetry: () => controller.fetchAllRetry());
      }

      final followed = controller.allFollowedStations;
      return RefreshIndicator(
        onRefresh: () => controller.fetchAllForFollowed(),
        color: AppColors.primary,
        backgroundColor: colors.surface,
        child: followed.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(height: 60.h),
                  Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 40.h, horizontal: 20.w),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            LucideIcons.heart,
                            size: 44.sp,
                            color: colors.textSecondary.withValues(alpha: 0.4),
                          ),
                          SizedBox(height: 12.h),
                          Text(
                            "No favourites yet",
                            style: TextStyle(
                              color: colors.textPrimary,
                              fontFamily: AppFonts.display,
                              fontSize: 17.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: 6.h),
                          Text(
                            "Tap the heart on a radio station, TV station or channel to keep it here.",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: colors.textSecondary,
                              fontSize: 13.sp,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(18.w, 0, 18.w, 90.h),
                itemCount: followed.length,
                separatorBuilder: (context, index) => SizedBox(height: 8.h),
                itemBuilder: (context, index) {
                  final station = followed[index];
                  return BroadcastItemCard(
                    station: station,
                    showTypeBadge: true,
                    onTap: () => _handleStationAction(station),
                    onDetailsTap: () => Get.toNamed(
                      AppRoutes.stationDetail,
                      arguments: station,
                    ),
                    onFollowTap: () => controller.toggleFollow(station.id),
                    onMessageTap: () => _handleStationAction(station),
                  );
                },
              ),
      );
    });
  }
}
