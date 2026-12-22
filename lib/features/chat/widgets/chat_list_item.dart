import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:studiopass/core/models/conversation_model.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/widgets/app_states.dart';
import 'package:studiopass/core/widgets/va_background.dart';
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

    // VA1: each chat is a glass row card (client design): photo · name + preview · time + unread count
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 18.w),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20.r),
          child: Ink(
            padding: EdgeInsets.all(13.r),
            decoration: vaGlass(context, radius: 20.r),
            child: Row(
              children: [
                _buildAvatar(),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildNameRow(colors),
                      SizedBox(height: 3.h),
                      Text(
                        conversation.lastMessage,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: unread ? colors.textPrimary : colors.textSecondary,
                          fontSize: 15.5.sp,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                // Unread: time at the top, count under it; read: the time alone, centred (client rows)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _formatTime(conversation.lastMessageTime),
                      style: TextStyle(
                        color: unread ? colors.accentText : colors.textSecondary,
                        fontWeight: unread ? FontWeight.w500 : FontWeight.w400,
                        fontSize: 13.sp,
                      ),
                    ),
                    if (unread) ...[
                      SizedBox(height: 9.h),
                      _buildUnreadBadge(colors),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar() {
    final logoUrl = conversation.stationLogo != null
        ? ProfileController.resolveAvatarUrl(conversation.stationLogo!)
        : null;
    return AppAvatar(url: logoUrl, radius: 26.r, fallbackIcon: Icons.radio);
  }

  Widget _buildNameRow(AppColorScheme colors) {
    return Row(
      children: [
        Flexible(
          child: Text(
            conversation.stationName,
            maxLines: 1,
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 17.sp,
              fontWeight: FontWeight.w500,
              letterSpacing: -0.3,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (conversation.isActive) ...[
          SizedBox(width: 5.w),
          Icon(Icons.verified, color: const Color(0xFF009FEB), size: 16.r),
        ],
      ],
    );
  }

  /// Round #00B4F5 count with the dark #021320 number (client .new)
  Widget _buildUnreadBadge(AppColorScheme colors) {
    return Container(
      constraints: BoxConstraints(minWidth: 20.r),
      height: 20.r,
      padding: EdgeInsets.symmetric(horizontal: 5.w),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Text(
        conversation.unreadCount > 99 ? '99+' : '${conversation.unreadCount}',
        style: TextStyle(
          color: colors.textOnPrimary,
          fontSize: 12.sp,
          fontWeight: FontWeight.w600,
          height: 1,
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
