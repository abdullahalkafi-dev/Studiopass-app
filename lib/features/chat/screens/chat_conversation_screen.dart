import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/services/show_service.dart';
import 'package:studiopass/core/widgets/app_states.dart';
import 'package:studiopass/core/widgets/custom_progress_dialog.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';
import 'package:studiopass/features/call/controllers/call_controller.dart';
import 'package:studiopass/features/call/widgets/call_bar.dart';
import 'package:studiopass/core/utils/app_contents.dart';
import '../controllers/chat_controller.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/chat_input_bar.dart';

/// A chat can be opened by tapping a station (the controller prepares everything first) or by tapping a
/// notification (only the route is known). The screen therefore tells the controller which station it
/// shows, and when it is left, instead of assuming someone else already did the work.
class ChatConversationScreen extends StatefulWidget {
  const ChatConversationScreen({super.key});

  @override
  State<ChatConversationScreen> createState() => _ChatConversationScreenState();
}

class _ChatConversationScreenState extends State<ChatConversationScreen> {
  late final ChatController controller;
  late final String stationId;

  @override
  void initState() {
    super.initState();
    controller = Get.find<ChatController>();
    stationId = Get.parameters['id'] ?? '';
    // After the first frame: the controller changes observable state, which must not happen during build
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.onChatScreenOpened(stationId));
  }

  @override
  void dispose() {
    // Deferred: observable changes while the widget tree is being torn down are not allowed
    Future.microtask(() => controller.onChatScreenClosed(stationId));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          children: [
            const CallBar(),
            const OfflineBanner(),
            _buildHeader(context, colors),
            _buildShowBanner(colors),
            Expanded(child: _buildMessageList(colors)),
            _buildBalanceBar(colors),
            ChatInputBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildShowBanner(dynamic colors) {
    return Obx(() {
      final showService = ShowService.to;
      if (showService.isChannel.value) return const SizedBox.shrink();

      // Reserve the banner's height while the show state is unknown, so the thread does not jump down later
      if (!showService.hasLoaded.value) {
        return SizedBox(
          height: 34.h,
          child: SkeletonShimmer(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
              child: SkeletonBox(height: 12.h),
            ),
          ),
        );
      }

      // The check itself failed: say so instead of claiming the station is off air
      if (showService.fetchFailed.value && !showService.isActive.value) {
        return GestureDetector(
          onTap: () => showService.refresh(),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
            color: Colors.grey.withValues(alpha: 0.15),
            child: Row(
              children: [
                Icon(Icons.sync_problem, size: 16.r, color: colors.textSecondary),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    "Couldn't check the show status. Tap to retry.",
                    style: TextStyle(color: colors.textSecondary, fontSize: 12.sp, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      final isActive = showService.isActive.value;
      final showName = showService.showName;
      final remaining = showService.timeRemaining;

      return Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        color: isActive
            ? const Color(0xFF00B2FF).withValues(alpha: 0.1)
            : Colors.orange.withValues(alpha: 0.1),
        child: Row(
          children: [
            Container(
              width: 8.r,
              height: 8.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isActive ? const Color(0xFF00B2FF) : Colors.orange,
              ),
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: Text(
                isActive
                    ? 'LIVE — ${showName ?? "Show"}${remaining > 0 ? " (${remaining ~/ 60 > 0 ? "${remaining ~/ 60}h " : ""}${remaining % 60}m left)" : ""}'
                    : 'OFFLINE — Messaging resumes when the next show starts',
                style: TextStyle(
                  color: isActive ? const Color(0xFF00B2FF) : Colors.orange,
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildHeader(BuildContext context, dynamic colors) {
    // Observed, so the name and logo appear as soon as a notification-opened chat has loaded them
    return Obx(() {
      final conversation = controller.conversations.firstWhereOrNull(
        (c) => c.stationId == stationId,
      );
      final stationName = conversation?.stationName ?? controller.activeStationName.value;
      final rawLogo = conversation?.stationLogo ??
          (controller.activeStationLogo.value.isNotEmpty ? controller.activeStationLogo.value : null);
      final stationLogo = rawLogo != null ? ProfileController.resolveAvatarUrl(rawLogo) : null;
      final isActive = conversation?.isActive ?? controller.activeStationActive.value;

      return Container(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          border: Border(
            bottom: BorderSide(color: colors.border, width: 0.5),
          ),
        ),
        child: Row(
          children: [
            IconButton(
              onPressed: () => Get.back(),
              icon: Icon(
                Icons.arrow_back_ios,
                color: colors.textPrimary,
                size: 22.r,
              ),
            ),
            Expanded(
              child: GestureDetector(
                onTap: () => _openStationProfile(stationId),
                child: Row(
                  children: [
                    AppAvatar(url: stationLogo, radius: 22.r, fallbackIcon: Icons.radio),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: stationName.isEmpty
                          ? SkeletonShimmer(child: SkeletonBox(width: 120.w, height: 14.h))
                          : Text(
                              stationName,
                              style: TextStyle(
                                color: colors.textPrimary,
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                    ),
                    if (isActive) ...[
                      SizedBox(width: 4.w),
                      Icon(
                        Icons.verified,
                        color: AppColors.primary,
                        size: 18.r,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const Spacer(),
            Obx(() {
              if (ShowService.to.isChannel.value) {
                return const SizedBox.shrink();
              }
              final isShowActive = ShowService.to.isActive.value;
              return GestureDetector(
                onTap: isShowActive ? () => _initiateCall(stationId, stationName, rawLogo, isActive) : null,
                child: Icon(
                  Icons.phone,
                  color: isShowActive ? colors.textPrimary : colors.textSecondary.withValues(alpha: 0.4),
                  size: 24.r,
                ),
              );
            }),
            SizedBox(width: 8.w),
          ],
        ),
      );
    });
  }

  /// Header tap: open the station's profile, loading the station first when the home lists do not have it yet.
  bool _openingProfile = false;
  Future<void> _openStationProfile(String stationId) async {
    if (stationId.isEmpty || _openingProfile) return;
    _openingProfile = true;
    final loadTimer = Timer(const Duration(milliseconds: 250), () => CustomProgressDialog.show());
    try {
      final station = await controller.stationForProfile(stationId);
      loadTimer.cancel();
      CustomProgressDialog.hide();
      if (!mounted) return;
      if (station != null) {
        Get.toNamed('/station/$stationId', arguments: station);
      } else {
        Get.snackbar('Station', 'Could not open the station profile. Check your connection and try again.');
      }
    } finally {
      loadTimer.cancel();
      _openingProfile = false;
    }
  }

  Future<void> _initiateCall(String stationId, String stationDisplayName, [String? stationLogo, bool isActive = false]) async {
    if (ShowService.to.isChannel.value) return;

    if (!ShowService.to.isActive.value) {
      Get.snackbar(
        'Show Offline',
        'Calls are only available during live shows.',
      );
      return;
    }

    if (controller.remainingMessages.value <= 0) {
      controller.showQuotaModal();
      return;
    }

    final showName = ShowService.to.showName ?? 'Live Show';
    final callController = Get.isRegistered<CallController>()
        ? Get.find<CallController>()
        : Get.put(CallController());

    // Dismissing the dialog cancels the request (the controller cancels the call as soon as it exists)
    CustomProgressDialog.show(onCancel: () => callController.cancelCall());

    final isQueued = await callController.requestCall(
      stationId: stationId,
      stationDisplayName: stationDisplayName,
      activeShowName: showName,
      stationLogoUrl: stationLogo,
      isActive: isActive,
      onRetry: () => _initiateCall(stationId, stationDisplayName, stationLogo, isActive),
    );

    CustomProgressDialog.hide();

    if (isQueued) {
      Get.toNamed(AppRoutes.call);
    }
  }

  Widget _buildBalanceBar(dynamic colors) {
    return Obx(() => Padding(
      padding: EdgeInsets.only(left: 16.w, right: 16.w, top: 4.h, bottom: 2.h),
      child: Row(
        children: [
          Icon(
            Icons.monetization_on_outlined,
            size: 14.r,
            color: colors.textSecondary,
          ),
          SizedBox(width: 4.w),
          Text(
            'Balance:',
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 12.sp,
            ),
          ),
          SizedBox(width: 4.w),
          Text(
            '${controller.remainingMessages.value}',
            style: TextStyle(
              color: controller.remainingMessages.value > 0
                  ? AppColors.primary
                  : AppColors.error,
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ));
  }

  Widget _buildMessageList(dynamic colors) {
    return Stack(
      children: [
        // Subtle splash-pattern chat wallpaper (low opacity so bubbles stay readable)
        Positioned.fill(
          child: Opacity(
            opacity: 0.06,
            child: Image.asset(
              AppAssets.bgImage,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ),
        Obx(() {
          final state = controller.threadState.value;
          final list = controller.messages;

          // Nothing to show yet: skeleton while loading, a retry when it failed, a hint when really empty
          if (list.isEmpty) {
            switch (state) {
              case LoadState.initial:
              case LoadState.loading:
              case LoadState.refreshing:
                return AppSkeletons.chatThread();
              case LoadState.error:
                return ErrorState(
                  message: controller.threadError.value ?? "Couldn't load this chat.",
                  onRetry: controller.refreshMessages,
                );
              case LoadState.loaded:
              case LoadState.empty:
                return const EmptyState(
                  icon: Icons.chat_bubble_outline,
                  title: 'No messages yet',
                  subtitle: 'Send a message to the station during a live show.',
                );
            }
          }

          final showOlderRow = controller.hasOlderMessages.value || controller.isLoadingOlder.value;
          return Column(
            children: [
              RefreshingBar(active: state == LoadState.refreshing),
              if (state == LoadState.error) StaleStrip(onRetry: controller.refreshMessages),
              Expanded(
                // reverse: offset 0 is the newest message, so the list opens at the bottom and new
                // messages need no manual scrolling; older ones load when the top is reached
                child: ListView.builder(
                  controller: controller.scrollController,
                  reverse: true,
                  padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                  itemCount: list.length + (showOlderRow ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == list.length) {
                      return Padding(
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        child: const Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      );
                    }

                    final position = list.length - 1 - index; // chronological position of this message
                    final message = list[position];
                    final children = <Widget>[];

                    // Date separator above the first message of each day
                    final prev = position > 0 ? list[position - 1] : null;
                    final showDate = prev == null || !_isSameDay(prev.timestamp, message.timestamp);
                    if (showDate) {
                      children.add(_buildDateSeparator(message.timestamp, colors));
                    }

                    children.add(ChatBubble(message: message));
                    return Column(
                      key: ValueKey(message.id),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: children,
                    );
                  },
                ),
              ),
            ],
          );
        }),
      ],
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Widget _buildDateSeparator(DateTime date, dynamic colors) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    String label;
    if (day == today) {
      label = 'Today';
    } else if (day == today.subtract(const Duration(days: 1))) {
      label = 'Yesterday';
    } else {
      label = '${date.day}/${date.month}/${date.year}';
    }

    return Center(
      child: Container(
        margin: EdgeInsets.symmetric(vertical: 10.h),
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 5.h),
        decoration: BoxDecoration(
          color: colors.cardBackground ?? Colors.black26,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: colors.border.withValues(alpha: 0.5)),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: colors.textSecondary,
            fontSize: 11.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
