import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/broadcast_item_card.dart';
import '../../../core/widgets/pill_tabs.dart';
import '../../../core/widgets/va_background.dart';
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
    // VA1: client search page - back arrow + left "Search" title on the page gradient, the glass
    // search field, the pill tab strip, then the same station rows as Home.
    return VaScaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () => Get.back(),
        ),
        titleSpacing: 0,
        title: const Text('Search'),
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(18.w, 4.h, 18.w, 0),
            child: _buildSearchField(context),
          ),
          // Category tabs (client top11 strip, 4 px wider than the page padding)
          Padding(
            padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 8.h),
            child: _buildCategoryChips(context),
          ),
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
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsets.fromLTRB(18.w, 4.h, 18.w, 24.h),
                      itemCount: results.length,
                      separatorBuilder: (context, index) => SizedBox(height: 8.h),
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

  /// Client search field: glass rounded rectangle (radius 14), ~45 high, search icon,
  /// 15 px text with a muted placeholder.
  Widget _buildSearchField(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? const Color(0xFFC2CCD2) : colors.textSecondary;
    return Container(
      height: 45.h,
      padding: EdgeInsets.symmetric(horizontal: 14.w),
      decoration: vaGlass(context, radius: 14.r),
      child: Row(
        children: [
          Icon(LucideIcons.search, color: muted, size: 19.sp),
          SizedBox(width: 11.w),
          Expanded(
            child: TextField(
              autofocus: true,
              textInputAction: TextInputAction.search,
              cursorColor: AppColors.primary,
              style: TextStyle(color: colors.textPrimary, fontSize: 15.sp),
              onChanged: controller.updateQuery,
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                contentPadding: EdgeInsets.zero,
                hintText: 'Radios, TVs or channels',
                hintStyle: TextStyle(color: muted, fontSize: 15.sp),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChips(BuildContext context) {
    const categories = ['All', 'Radios', 'TVs', 'Channels'];
    return Obx(() {
      final selected = categories.indexOf(controller.selectedCategory.value);
      return PillTabs(
        labels: categories,
        selected: selected < 0 ? 0 : selected,
        onChanged: (i) => controller.updateCategory(categories[i]),
      );
    });
  }

  Widget _buildEmptyState(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            LucideIcons.searchX,
            size: 52.sp,
            color: colors.textSecondary.withValues(alpha: 0.45),
          ),
          SizedBox(height: 16.h),
          Text(
            controller.searchQuery.value.isEmpty
                ? 'Type something to search'
                : 'No results found',
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 15.sp,
            ),
          ),
        ],
      ),
    );
  }
}
