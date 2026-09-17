import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/models/station_model.dart';
import 'package:studiopass/core/services/show_service.dart';
import 'package:studiopass/core/widgets/custom_progress_dialog.dart';
import 'package:studiopass/core/routes/app_routes.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';
import 'package:studiopass/features/home/controllers/home_controller.dart';
import 'package:studiopass/features/call/controllers/call_controller.dart';
import 'package:studiopass/features/call/widgets/call_bar.dart';
import 'package:studiopass/core/utils/app_contents.dart';
import '../controllers/chat_controller.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/chat_input_bar.dart';

class ChatConversationScreen extends GetView<ChatController> {
  const ChatConversationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final conversationId = Get.parameters['id'] ?? '';

    final conversation = controller.conversations.firstWhereOrNull(
      (c) => c.stationId == conversationId,
    );

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          children: [
            const CallBar(),
            _buildHeader(context, colors, conversation, conversationId),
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
      if (!showService.hasLoaded.value) return const SizedBox.shrink();
      if (showService.isChannel.value) return const SizedBox.shrink();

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

  Widget _buildHeader(
    BuildContext context,
    dynamic colors,
    dynamic conversation,
    String stationId,
  ) {
    final stationName = conversation?.stationName ?? controller.activeStationName.value;
    final rawLogo = conversation?.stationLogo ?? (controller.activeStationLogo.value.isNotEmpty ? controller.activeStationLogo.value : null);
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
              onTap: () {
                final station = _findStation(stationId);
                if (station != null) Get.toNamed('/station/$stationId', arguments: station);
              },
              child: Row(
                children: [
                  _buildStationAvatar(colors, stationLogo),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Text(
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
  }

  Widget _buildStationAvatar(dynamic colors, String? logoUrl) {
    return CircleAvatar(
      radius: 22.r,
      backgroundColor: colors.border,
      backgroundImage: logoUrl != null && logoUrl.isNotEmpty
          ? NetworkImage(logoUrl)
          : null,
      child: (logoUrl == null || logoUrl.isEmpty)
          ? Icon(Icons.radio, size: 22.r, color: colors.textSecondary)
          : null,
    );
  }

  StationModel? _findStation(String stationId) {
    try {
      final homeController = Get.find<HomeController>();
      for (final list in [
        homeController.radioList,
        homeController.tvList,
        homeController.channelsList,
      ]) {
        final idx = list.indexWhere((s) => s.id == stationId);
        if (idx != -1) return list[idx];
      }
    } catch (_) {}
    return null;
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

    CustomProgressDialog.show();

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
          return RefreshIndicator(
            onRefresh: () => controller.refreshMessages(),
            color: AppColors.primary,
            child: controller.messages.isEmpty
                ? ListView(
                    children: [
                      SizedBox(height: 200.h),
                      Center(
                        child: Text(
                          'No messages yet',
                          style: TextStyle(
                            color: colors.textSecondary,
                            fontSize: 16.sp,
                          ),
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    controller: controller.scrollController,
                    padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                    itemCount: controller.messages.length,
                    itemBuilder: (context, index) {
                      final message = controller.messages[index];
                      final children = <Widget>[];

                      // Date separator when day changes
                      final prev = index > 0 ? controller.messages[index - 1] : null;
                      final showDate = prev == null ||
                          !_isSameDay(prev.timestamp, message.timestamp);
                      if (showDate) {
                        children.add(_buildDateSeparator(message.timestamp, colors));
                      }

                      children.add(ChatBubble(message: message));
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: children,
                      );
                    },
                  ),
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
