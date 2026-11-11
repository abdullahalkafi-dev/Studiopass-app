import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:studiopass/core/models/conversation_model.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/widgets/app_states.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';
import '../utils/chat_timeline.dart';

class ChatListItem extends StatelessWidget {
  final ConversationModel conversation;
  final VoidCallback onTap;

  const ChatListItem({
    super.key,
    required this.conversation,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    final unread = conversation.unreadCount > 0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            color: Colors.transparent,
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
            child: Row(
              children: [
                _buildAvatar(colors),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildNameRow(colors),
                      SizedBox(height: 4.h),
                      Text(
                        conversation.lastMessage,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: unread
                              ? colors.textPrimary
                              : colors.textSecondary,
                          fontWeight: unread
                              ? FontWeight.w600
                              : FontWeight.normal,
                          fontSize: 13.5.sp,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _formatTime(conversation.lastMessageTime),
                      style: TextStyle(
                        color: unread
                            ? AppColors.primary
                            : colors.textSecondary,
                        fontWeight: unread
                            ? FontWeight.w600
                            : FontWeight.normal,
                        fontSize: 12.sp,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    if (conversation.unreadCount > 0) _buildUnreadBadge(),
                  ],
                ),
              ],
            ),
          ),
        ),
        // Thin divider that starts after the avatar, like WhatsApp
        Padding(
          padding: EdgeInsets.only(left: 16.w + 56.r + 12.w),
          child: Divider(
            height: 1,
            thickness: 0.5,
            color: colors.border.withValues(alpha: 0.6),
          ),
        ),
      ],
    );
  }

  Widget _buildAvatar(dynamic colors) {
    final logoUrl = conversation.stationLogo != null
        ? ProfileController.resolveAvatarUrl(conversation.stationLogo!)
        : null;
    return AppAvatar(url: logoUrl, radius: 28.r, fallbackIcon: Icons.radio);
  }

  Widget _buildNameRow(dynamic colors) {
    return Row(
      children: [
        Flexible(
          child: Text(
            conversation.stationName,
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 16.sp,
              fontWeight: FontWeight.w600,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (conversation.isActive) ...[
          SizedBox(width: 4.w),
          Icon(Icons.verified, color: AppColors.primary, size: 18.r),
        ],
      ],
    );
  }

  Widget _buildUnreadBadge() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Text(
        '${conversation.unreadCount}',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    final localTime = time.toLocal();
    final now = DateTime.now();
    final diff = now.difference(localTime);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    // Older: Yesterday, the weekday (this week), or the date: never a bare clock time
    return chatDayLabel(localTime, now);
  }
}
