import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:studiopass/core/models/message_model.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/widgets/full_screen_image_viewer.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';

class ChatBubble extends StatelessWidget {
  final MessageModel message;

  const ChatBubble({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);
    return message.isSentByMe ? _buildSentBubble(context) : _buildReceivedBubble(context, colors);
  }

  Widget _buildSentBubble(BuildContext context) {
    final resolvedUrl = ProfileController.resolveAvatarUrl(message.imageUrl);
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: EdgeInsets.only(left: 60.w, bottom: 8.h),
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF00B2FF), Color(0xFF00E5FF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(16.r),
            topRight: Radius.circular(16.r),
            bottomLeft: Radius.circular(16.r),
            bottomRight: Radius.circular(4.r),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (message.text != null)
              Text(
                message.text!,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15.sp,
                ),
              ),
            if (message.imageUrl != null) ...[
              GestureDetector(
                onTap: () {
                  FullScreenImageViewer.show(context, imageUrl: resolvedUrl);
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8.r),
                  child: Image.network(
                    resolvedUrl,
                    width: 200.w,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 200.w,
                      height: 150.h,
                      decoration: BoxDecoration(
                        color: Colors.white12,
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Icon(Icons.image, color: Colors.white54, size: 40.r),
                    ),
                  ),
                ),
              ),
            ],
            SizedBox(height: 4.h),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  (() { final t = message.timestamp.toLocal(); final h = t.hour; final m = t.minute.toString().padLeft(2, '0'); final period = h >= 12 ? 'PM' : 'AM'; final h12 = h == 0 ? 12 : (h > 12 ? h - 12 : h); return '$h12:$m $period'; })(),
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11.sp,
                  ),
                ),
                SizedBox(width: 4.w),
                Icon(
                  Icons.done_all,
                  size: 15.r,
                  color: const Color(0xFF004368),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReceivedBubble(BuildContext context, dynamic colors) {
    final resolvedUrl = ProfileController.resolveAvatarUrl(message.imageUrl);
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(right: 60.w, bottom: 8.h),
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: colors.inputBackground,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(16.r),
            topRight: Radius.circular(16.r),
            bottomRight: Radius.circular(16.r),
            bottomLeft: Radius.circular(4.r),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (message.text != null)
              Text(
                message.text!,
                style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 15.sp,
                ),
              ),
            if (message.imageUrl != null) ...[
              GestureDetector(
                onTap: () {
                  FullScreenImageViewer.show(context, imageUrl: resolvedUrl);
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8.r),
                  child: Image.network(
                    resolvedUrl,
                    width: 200.w,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 200.w,
                      height: 150.h,
                      decoration: BoxDecoration(
                        color: colors.border,
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Icon(Icons.image, color: colors.textSecondary, size: 40.r),
                    ),
                  ),
                ),
              ),
            ],
            SizedBox(height: 4.h),
            Text(
              (() { final t = message.timestamp.toLocal(); final h = t.hour; final m = t.minute.toString().padLeft(2, '0'); final period = h >= 12 ? 'PM' : 'AM'; final h12 = h == 0 ? 12 : (h > 12 ? h - 12 : h); return '$h12:$m $period'; })(),
              style: TextStyle(
                color: colors.textSecondary,
                fontSize: 11.sp,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
