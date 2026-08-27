import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/models/station_model.dart';
import 'package:studiopass/core/services/show_service.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';
import 'package:studiopass/features/home/controllers/home_controller.dart';
import 'package:studiopass/features/call/controllers/call_controller.dart';
import 'package:studiopass/features/call/widgets/call_bar.dart';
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
    final isVerified = conversation?.isVerified ?? controller.activeStationVerified.value;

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
                  if (isVerified) ...[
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
              onTap: isShowActive ? () => _initiateCall(stationId, stationName) : null,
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

  Future<void> _initiateCall(String stationId, String stationDisplayName) async {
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

    // Navigate to queue screen immediately (shows loading state)
    Get.toNamed('/call/queue');

    // Fire request — if it fails, pop back to chat
    await callController.requestCall(
      stationId: stationId,
      stationDisplayName: stationDisplayName,
      activeShowName: showName,
    );

    // If request failed (state went back to idle), pop back from queue screen
    if (callController.state.value != CallState.queued &&
        callController.state.value != CallState.connecting) {
      if (Get.currentRoute == '/call/queue') {
        Get.back();
      }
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
    return Obx(() {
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
                  return ChatBubble(message: message);
                },
              ),
      );
    });
  }
}
