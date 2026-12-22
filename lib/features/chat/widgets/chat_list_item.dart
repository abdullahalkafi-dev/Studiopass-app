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

    // VA1: each chat is a row card (client design) instead of a divider list
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.fromLTRB(12.w, 12.h, 14.w, 12.h),
          decoration: BoxDecoration(
            color: colors.cardBackground,
            borderRadius: BorderRadius.circular(19.r),
            border: Border.all(color: colors.cardBorder),
            boxShadow: isDark
                ? null
                : const [BoxShadow(color: Color(0x0D0D4769), blurRadius: 18, offset: Offset(0, 5))],
          ),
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
                        color: unread ? colors.textPrimary : colors.textSecondary,
                        fontWeight: unread ? FontWeight.w600 : FontWeight.normal,
                        fontSize: 14.sp,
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
                      color: unread ? colors.accentText : colors.textSecondary,
                      fontWeight: unread ? FontWeight.w600 : FontWeight.normal,
                      fontSize: 12.5.sp,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  if (conversation.unreadCount > 0) _buildUnreadBadge(colors),
                ],
              ),
            ],
          ),
        ),
      ),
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
              fontSize: 16.5.sp,
              fontWeight: FontWeight.w600,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (conversation.isActive) ...[
          SizedBox(width: 4.w),
          Icon(Icons.verified, color: AppColors.primary, size: 17.r),
        ],
      ],
    );
  }

  Widget _buildUnreadBadge(AppColorScheme colors) {
    return Container(
      constraints: BoxConstraints(minWidth: 22.r),
      height: 22.r,
      padding: EdgeInsets.symmetric(horizontal: 6.w),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(11.r),
      ),
      child: Text(
        '${conversation.unreadCount}',
        style: TextStyle(
          color: colors.textOnPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w700,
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
