import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import '../controllers/chat_controller.dart';
import '../widgets/chat_list_item.dart';

class ChatListScreen extends GetView<ChatController> {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, colors),
            _buildTabs(colors),
            SizedBox(height: 8.h),
            Expanded(child: _buildChatList(colors)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, dynamic colors) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22.r,
            backgroundColor: colors.border,
            child: Icon(Icons.person, size: 22.r, color: colors.textSecondary),
          ),
          SizedBox(width: 12.w),
          Text(
            'Chats',
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 24.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Spacer(),
          Icon(
            Icons.menu,
            color: colors.textPrimary,
            size: 26.r,
          ),
        ],
      ),
    );
  }

  Widget _buildTabs(dynamic colors) {
    final tabs = ['All', 'Unread', 'Favourites'];

    return Obx(() => Container(
      margin: EdgeInsets.symmetric(horizontal: 16.w),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        children: List.generate(tabs.length, (index) {
          final isSelected = controller.selectedTab.value == index;
          return Expanded(
            child: GestureDetector(
              onTap: () => controller.changeTab(index),
              child: Container(
                padding: EdgeInsets.symmetric(vertical: 10.h),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  tabs[index],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isSelected ? Colors.white : colors.textSecondary,
                    fontSize: 14.sp,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    ));
  }

  Widget _buildChatList(dynamic colors) {
    return Obx(() {
      final filtered = controller.filteredConversations;
      if (filtered.isEmpty) {
        return Center(
          child: Text(
            'No conversations yet',
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 16.sp,
            ),
          ),
        );
      }
      return ListView.separated(
        padding: EdgeInsets.only(top: 8.h),
        itemCount: filtered.length,
        separatorBuilder: (_, __) => Divider(
          height: 1,
          indent: 72.w,
          color: colors.divider,
        ),
        itemBuilder: (context, index) {
          final conversation = filtered[index];
          return ChatListItem(
            conversation: conversation,
            onTap: () => controller.openConversation(conversation.id),
          );
        },
      );
    });
  }
}
