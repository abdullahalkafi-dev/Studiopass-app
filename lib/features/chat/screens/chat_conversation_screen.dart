import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import '../controllers/chat_controller.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/chat_input_bar.dart';

class ChatConversationScreen extends GetView<ChatController> {
  const ChatConversationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final conversationId = Get.parameters['id'] ?? '';

    // Load messages when screen opens
    if (controller.activeConversationId.value != conversationId) {
      controller.activeConversationId.value = conversationId;
      controller.loadDemoMessages(conversationId);
    }

    final conversation = controller.conversations.firstWhereOrNull(
      (c) => c.id == conversationId,
    );

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, colors, conversation),
            Expanded(child: _buildMessageList(colors)),
            ChatInputBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    dynamic colors,
    dynamic conversation,
  ) {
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
          _buildStationAvatar(colors, conversation),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        conversation?.stationName ?? '',
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (conversation?.isVerified == true) ...[
                      SizedBox(width: 4.w),
                      Icon(
                        Icons.verified,
                        color: AppColors.primary,
                        size: 18.r,
                      ),
                    ],
                  ],
                ),
                SizedBox(height: 2.h),
                Text(
                  conversation?.isOnline == true ? 'Active now' : 'Offline',
                  style: TextStyle(
                    color: const Color(0xFF00E676),
                    fontSize: 12.sp,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.phone,
            color: colors.textPrimary,
            size: 24.r,
          ),
          SizedBox(width: 8.w),
        ],
      ),
    );
  }

  Widget _buildStationAvatar(dynamic colors, dynamic conversation) {
    return Stack(
      children: [
        CircleAvatar(
          radius: 22.r,
          backgroundColor: colors.border,
          backgroundImage: conversation?.stationLogo != null
              ? NetworkImage(conversation!.stationLogo!)
              : null,
          child: conversation?.stationLogo == null
              ? Icon(Icons.radio, size: 22.r, color: colors.textSecondary)
              : null,
        ),
        if (conversation?.isOnline == true)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 12.r,
              height: 12.r,
              decoration: BoxDecoration(
                color: const Color(0xFF00E676),
                shape: BoxShape.circle,
                border: Border.all(
                  color: colors.cardBackground,
                  width: 2,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildMessageList(dynamic colors) {
    return Obx(() {
      if (controller.messages.isEmpty) {
        return Center(
          child: Text(
            'No messages yet',
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 16.sp,
            ),
          ),
        );
      }
      return ListView.builder(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        itemCount: controller.messages.length,
        itemBuilder: (context, index) {
          final message = controller.messages[index];
          return ChatBubble(message: message);
        },
      );
    });
  }
}
