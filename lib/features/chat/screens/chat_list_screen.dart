import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/widgets/app_states.dart';
import 'package:studiopass/core/widgets/pill_tabs.dart';
import 'package:studiopass/core/widgets/va_background.dart';
import '../controllers/chat_controller.dart';
import '../widgets/chat_list_item.dart';

class ChatListScreen extends GetView<ChatController> {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent, // VA1: MainScreen paints the page background
      body: VaBackground(
        child: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, colors),
            Obx(() => controller.isSearchOpen.value
                ? _buildSearchField(colors)
                : const SizedBox.shrink()),
            _buildTabs(colors),
            SizedBox(height: 8.h),
            Expanded(
              child: PageView(
                controller: controller.pageController,
                onPageChanged: (index) => controller.onTabPageChanged(index),
                children: [
                  _buildChatListForTab(0, colors),
                  _buildChatListForTab(1, colors),
                  _buildChatListForTab(2, colors),
                ],
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  /// VA1: large "Chats" title with a round glass search button (client design)
  Widget _buildHeader(BuildContext context, dynamic colors) {
    return Padding(
      padding: EdgeInsets.fromLTRB(18.w, 12.h, 16.w, 10.h),
      child: Row(
        children: [
          Text(
            'Chats',
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 28.sp,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: () => controller.toggleSearch(),
            child: Container(
              width: 42.r,
              height: 42.r,
              decoration: vaGlass(context, circle: true),
              child: Obx(() => Icon(
                controller.isSearchOpen.value ? Icons.close_rounded : Icons.search_rounded,
                color: colors.textPrimary,
                size: 22.r,
              )),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField(dynamic colors) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
      child: TextField(
        controller: controller.searchController,
        autofocus: true,
        style: TextStyle(
          color: colors.textPrimary,
          fontSize: 14.sp,
        ),
        decoration: InputDecoration(
          hintText: 'Search conversations...',
          hintStyle: TextStyle(
            color: colors.textSecondary,
            fontSize: 14.sp,
          ),
          prefixIcon: Icon(Icons.search, color: colors.textSecondary, size: 20.r),
          filled: true,
          fillColor: colors.cardBackground,
          contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18.r),
            borderSide: BorderSide(color: colors.cardBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18.r),
            borderSide: BorderSide(color: colors.cardBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18.r),
            borderSide: const BorderSide(color: AppColors.primary, width: 1.3),
          ),
        ),
        onChanged: (value) => controller.searchQuery.value = value,
      ),
    );
  }

  /// VA1: pill tabs; Unread shows how many chats have unread replies
  Widget _buildTabs(dynamic colors) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 0),
      child: Obx(() => PillTabs(
            labels: const ['All', 'Unread', 'Favourites'],
            selected: controller.selectedTab.value,
            onChanged: controller.changeTab,
            counts: [0, controller.conversations.where((c) => c.unreadCount > 0).length, 0],
          )),
    );
  }

  Widget _buildChatListForTab(int tabIndex, dynamic colors) {
    return Obx(() {
      final filtered = controller.getConversationsForTab(tabIndex);
      final emptyMessage = controller.searchQuery.value.isNotEmpty
          ? (tabIndex == 1
              ? 'No matching unread conversations'
              : tabIndex == 2
                  ? 'No matching favourites'
                  : 'No matching conversations')
          : (tabIndex == 1
              ? 'No unread conversations'
              : tabIndex == 2
                  ? 'No favourite conversations yet'
                  : 'No conversations yet');

      // Whether anything is loaded at all (not whether THIS tab has rows): decides skeleton vs content
      final hasContent = controller.conversations.isNotEmpty;
      final loadingMore = controller.isLoadingMoreConversations.value;

      return StateView(
        state: controller.conversationsState.value,
        hasContent: hasContent,
        skeleton: AppSkeletons.conversationList(),
        errorMessage: controller.conversationsError.value,
        onRetry: controller.refreshConversations,
        empty: EmptyState(
          icon: Icons.chat_bubble_outline,
          title: emptyMessage,
          subtitle: 'Open a station and send your first message to start a conversation.',
        ),
        content: Column(
          children: [
            // The search failed but some rows are shown (the ones already loaded): say the list may be incomplete
            if (filtered.isNotEmpty && controller.filterError.value != null && controller.isServerFilterActive)
              StaleStrip(
                message: "Couldn't search all conversations. Showing what is loaded.",
                onRetry: controller.retryFilter,
              ),
            Expanded(
              child: RefreshIndicator(
          onRefresh: () => controller.refreshConversations(),
          color: AppColors.primary,
          child: filtered.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    SizedBox(height: 160.h),
                    // A failed search must not look like "nothing found": say it failed, with a retry
                    if (controller.filterError.value != null && controller.isServerFilterActive)
                      ErrorState(
                        message: "Couldn't search your conversations. Check your connection and try again.",
                        onRetry: controller.retryFilter,
                      )
                    else
                      Center(
                        // The server is still looking through all conversations: do not claim there is nothing yet
                        child: controller.isFilterLoading.value
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(
                                emptyMessage,
                                style: TextStyle(
                                  color: colors.textSecondary,
                                  fontSize: 16.sp,
                                ),
                              ),
                      ),
                  ],
                )
              : NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    // Near the end of the list: fetch the next 20 conversations
                    if (notification.metrics.pixels >= notification.metrics.maxScrollExtent - 200) {
                      controller.loadMoreConversations();
                    }
                    return false;
                  },
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.only(top: 8.h, bottom: 80.h),
                    itemCount: filtered.length + (loadingMore ? 1 : 0),
                    separatorBuilder: (context, index) => SizedBox(height: 10.h),
                    itemBuilder: (context, index) {
                      if (index == filtered.length) {
                        return Padding(
                          padding: EdgeInsets.symmetric(vertical: 16.h),
                          child: const Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        );
                      }
                      final conversation = filtered[index];
                      return ChatListItem(
                        conversation: conversation,
                        onTap: () => controller.openConversation(
                          conversation.stationId,
                          conversation.msisdn ?? '',
                          conversation.stationName,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}
