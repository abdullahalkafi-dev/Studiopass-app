import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/broadcast_item_card.dart';
import '../controllers/global_search_controller.dart';

import '../../../core/models/station_model.dart';
import '../../../features/chat/controllers/chat_controller.dart';
import '../../../features/home/controllers/home_controller.dart';
import '../../../features/channel_poll/screens/channel_poll_list_screen.dart';
import '../../../features/challenge/screens/challenge_list_screen.dart';

class SearchScreen extends GetView<GlobalSearchController> {
  const SearchScreen({super.key});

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
    final colors = AppColorScheme.of(context);

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colors.textPrimary),
          onPressed: () => Get.back(),
        ),
        title: TextField(
          autofocus: true,
          style: TextStyle(color: colors.textPrimary, fontSize: 16.sp),
          onChanged: controller.updateQuery,
          decoration: InputDecoration(
            hintText: 'Search radios, tvs, channels...',
            hintStyle: TextStyle(color: colors.textSecondary, fontSize: 16.sp),
            border: InputBorder.none,
          ),
        ),
      ),
      body: Column(
        children: [
          SizedBox(height: 10.h),
          // Category Chips
          _buildCategoryChips(context),
          SizedBox(height: 20.h),
          // Results
          Expanded(
            child: Obx(() {
              final results = controller.filteredResults;
              final searching = controller.isSearchingRemote.value;
              if (results.isEmpty) {
                // Waiting for the server: a skeleton, not "No results found" (which may turn out wrong)
                if (searching) return AppSkeletons.stationList(count: 4);
                if (controller.searchFailed.value) {
                  return ErrorState(
                    message: "Couldn't search. Check your connection and try again.",
                    onRetry: () => controller.updateQuery(controller.searchQuery.value),
                  );
                }
                return _buildEmptyState(context);
              }
              return Column(
                children: [
                  RefreshingBar(active: searching),
                  if (controller.searchFailed.value)
                    const StaleStrip(),
                  Expanded(
                    child: ListView.separated(
                      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
                      itemCount: results.length,
                      separatorBuilder: (context, index) => SizedBox(height: 16.h),
                      itemBuilder: (context, index) {
                        return BroadcastItemCard(
                          station: results[index],
                          showTypeBadge: true,
                          onTap: () => _handleStationAction(results[index]),
                          onDetailsTap: () => Get.toNamed(
                            AppRoutes.stationDetail,
                            arguments: results[index],
                          ),
                          onFollowTap: () {
                            if (Get.isRegistered<HomeController>()) {
                              Get.find<HomeController>().toggleFollow(results[index].id);
                            }
                          },
                          onMessageTap: () => _handleStationAction(results[index]),
                        );
                      },
                    ),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChips(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final categories = ['All', 'Radios', 'TVs', 'Channels'];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Row(
        children: categories.map((cat) {
          return Obx(() {
            bool isSelected = controller.selectedCategory.value == cat;
            return Padding(
              padding: EdgeInsets.only(right: 10.w),
              child: ChoiceChip(
                label: Text(cat),
                selected: isSelected,
                onSelected: (selected) {
                  if (selected) controller.updateCategory(cat);
                },
                backgroundColor: colors.border,
                selectedColor: AppColors.primary,
                labelStyle: TextStyle(
                  color: isSelected ? colors.textOnPrimary : colors.textSecondary,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20.r),
                ),
                showCheckmark: false,
              ),
            );
          });
        }).toList(),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off,
            size: 64.sp,
            color: colors.textSecondary.withOpacity(0.3),
          ),
          SizedBox(height: 16.h),
          Text(
            controller.searchQuery.value.isEmpty
                ? 'Type something to search'
                : 'No results found',
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 16.sp,
            ),
          ),
        ],
      ),
    );
  }
}
