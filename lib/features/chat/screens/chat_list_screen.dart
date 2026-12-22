import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/theme/app_theme.dart';
import 'package:studiopass/core/widgets/app_states.dart';
import 'package:studiopass/core/widgets/pill_tabs.dart';
import 'package:studiopass/core/widgets/va_background.dart';
import '../controllers/chat_controller.dart';
import '../widgets/chat_list_item.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  ChatController get controller => Get.find<ChatController>();

  /// The search field is always on screen (client design); the round search button focuses it
  final _searchFocus = FocusNode();

  @override
  void dispose() {
    _searchFocus.dispose();
    super.dispose();
  }

  void _clearSearch() {
    controller.searchController.clear();
    controller.searchQuery.value = '';
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent, // VA1: MainScreen paints the page background
      floatingActionButton: _buildNewChatButton(),
      body: VaBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(context, colors),
              _buildSearchField(context, colors),
              _buildTabs(colors),
              SizedBox(height: 6.h),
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

  /// VA1: "Chats" in Space Grotesk with a round glass search button (client design)
  Widget _buildHeader(BuildContext context, AppColorScheme colors) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20.w, 10.h, 18.w, 12.h),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Chats',
              style: TextStyle(
                fontFamily: AppFonts.display,
                color: colors.textPrimary,
                fontSize: 30.sp,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.6,
              ),
            ),
          ),
          Semantics(
            button: true,
            label: 'Search conversations',
            child: InkResponse(
              onTap: () => _searchFocus.requestFocus(),
              radius: 24.r,
              child: Container(
                width: 42.r,
                height: 42.r,
                decoration: vaGlass(context, circle: true),
                child: Icon(LucideIcons.search, color: colors.textPrimary, size: 21.r),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Always visible (client design); filters exactly as before through the controller's search query
  Widget _buildSearchField(BuildContext context, AppColorScheme colors) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final hint = TextStyle(color: colors.textSecondary, fontSize: 15.sp);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 18.w),
      child: Container(
        height: 46.r,
        // Glass with the client's faint cyan tint at the right end
        decoration: vaGlass(context, radius: 14.r, shadow: false).copyWith(
          gradient: dark
              ? null
              : const LinearGradient(
                  begin: Alignment(-1, -0.4),
                  end: Alignment(1, 0.4),
                  colors: [Color(0xE6FFFFFF), Color(0x9EE5F8FF)],
                ),
        ),
        child: Row(
          children: [
            SizedBox(width: 14.w),
            Icon(LucideIcons.search, color: colors.textSecondary, size: 19.r),
            SizedBox(width: 10.w),
            Expanded(
              child: TextField(
                controller: controller.searchController,
                focusNode: _searchFocus,
                textInputAction: TextInputAction.search,
                style: TextStyle(color: colors.textPrimary, fontSize: 15.sp),
                decoration: InputDecoration(
                  hintText: 'Search conversations',
                  hintStyle: hint,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 10.r),
                ),
                onChanged: (value) => controller.searchQuery.value = value,
              ),
            ),
            Obx(() => controller.searchQuery.value.isEmpty
                ? SizedBox(width: 12.w)
                : IconButton(
                    tooltip: 'Clear search',
                    onPressed: _clearSearch,
                    icon: Icon(LucideIcons.x, color: colors.textSecondary, size: 18.r),
                  )),
          ],
        ),
      ),
    );
  }

  /// VA1: floating round-square new-chat button (client .fab): opens the station search to start a chat
  Widget _buildNewChatButton() {
    return Semantics(
      button: true,
      label: 'New chat',
      child: Container(
        width: 64.r,
        height: 64.r,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(22.r),
          boxShadow: const [BoxShadow(color: Color(0x380036B6), blurRadius: 19, offset: Offset(0, 7))],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(22.r),
            onTap: () => Get.toNamed(AppRoutes.search),
            child: Icon(LucideIcons.messageCircle, color: const Color(0xFF021320), size: 27.r),
          ),
        ),
      ),
    );
  }

  /// VA1: pill tabs; Unread shows how many chats have unread replies
  Widget _buildTabs(dynamic colors) {
    return Padding(
      padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 0),
      child: Obx(() => PillTabs(
            labels: const ['All', 'Unread', 'Favourites'],
            selected: controller.selectedTab.value,
            onChanged: controller.changeTab,
            pageController: controller.pageController,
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
          icon: LucideIcons.messageCircle,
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
                    // Bottom room so the last row can scroll clear of the new-chat button
                    padding: EdgeInsets.only(top: 8.h, bottom: 100.h),
                    itemCount: filtered.length + (loadingMore ? 1 : 0),
                    separatorBuilder: (context, index) => SizedBox(height: 8.h),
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
