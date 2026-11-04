import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';
import 'package:studiopass/core/models/message_model.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/widgets/full_screen_image_viewer.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';
import 'package:studiopass/features/chat/controllers/chat_controller.dart';
import 'voice_note_player.dart';

class ChatBubble extends StatelessWidget {
  final MessageModel message;

  const ChatBubble({super.key, required this.message});

  String _formatTime(DateTime time) {
    final t = time.toLocal();
    final h = t.hour;
    final m = t.minute.toString().padLeft(2, '0');
    final period = h >= 12 ? 'PM' : 'AM';
    final h12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '$h12:$m $period';
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorScheme.of(context);

    if (message.deletedForEveryone) {
      return Align(
        alignment: message.isSentByMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: EdgeInsets.symmetric(horizontal: 40.w, vertical: 4.h),
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
          decoration: BoxDecoration(
            color: colors.inputBackground.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: colors.border.withValues(alpha: 0.5)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.block, size: 14.r, color: colors.textSecondary),
              SizedBox(width: 6.w),
              Text(
                'This message was deleted',
                style: TextStyle(
                  color: colors.textSecondary,
                  fontSize: 13.sp,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return message.isSentByMe
        ? _buildSentBubble(context)
        : _buildReceivedBubble(context, colors);
  }

  Widget _buildSticker(double size) {
    final path = message.stickerUrl ?? '';
    if (path.isEmpty) return const SizedBox.shrink();
    // Local bundled asset
    if (path.startsWith('assets/')) {
      return SvgPicture.asset(path, width: size, height: size, fit: BoxFit.contain);
    }
    // API-relative /stickers/heart.svg → map to local asset by filename
    if (path.startsWith('/stickers/')) {
      final name = path.split('/').last;
      return SvgPicture.asset('assets/stickers/$name', width: size, height: size, fit: BoxFit.contain);
    }
    return SvgPicture.network(path, width: size, height: size, fit: BoxFit.contain);
  }

  Widget _buildMetaRow(BuildContext context, {required bool isSentByMe}) {
    final colors = AppColorScheme.of(context);
    final timeColor = isSentByMe
        ? Colors.white.withValues(alpha: 0.75)
        : colors.textSecondary;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (message.isEdited) ...[
          Text(
            'Edited',
            style: TextStyle(
              color: timeColor,
              fontSize: 10.sp,
              fontStyle: FontStyle.italic,
            ),
          ),
          SizedBox(width: 4.w),
        ],
        Text(
          _formatTime(message.timestamp),
          style: TextStyle(color: timeColor, fontSize: 10.5.sp),
        ),
        if (isSentByMe) ...[
          SizedBox(width: 4.w),
          if (message.isFailed) ...[
            Icon(Icons.error_outline, size: 14.r, color: Colors.redAccent),
            SizedBox(width: 4.w),
            Text(
              'Not sent. Tap to retry',
              style: TextStyle(color: Colors.white70, fontSize: 10.sp, fontStyle: FontStyle.italic),
            ),
          ]
          else if (message.id.startsWith('temp_'))
            SizedBox(
              width: 10.r,
              height: 10.r,
              child: const CircularProgressIndicator(
                strokeWidth: 1.5,
                color: Colors.white70,
              ),
            )
          else if (message.isRead)
            Icon(Icons.done_all, size: 14.r, color: Colors.lightBlueAccent)
          else
            Icon(Icons.done_all, size: 14.r, color: Colors.white70),
        ],
      ],
    );
  }

  /// A message that never reached the server can only be sent again or thrown away.
  void _showFailedActions(BuildContext context) {
    final colors = AppColorScheme.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: colors.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.refresh_rounded, color: colors.textPrimary),
              title: Text('Try again', style: TextStyle(color: colors.textPrimary)),
              onTap: () {
                Navigator.of(sheetContext).pop();
                Get.find<ChatController>().retryMessage(message);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
              title: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
              onTap: () {
                Navigator.of(sheetContext).pop();
                Get.find<ChatController>().discardFailedMessage(message.id);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showMessageActions(BuildContext context) {
    if (message.isFailed) {
      _showFailedActions(context);
      return;
    }
    final colors = AppColorScheme.of(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: colors.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (ctx) {
        final canCopy = message.text != null && message.text!.trim().isNotEmpty;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (canCopy)
                ListTile(
                  leading: const Icon(Icons.copy_rounded),
                  title: const Text('Copy'),
                  onTap: () {
                    Navigator.pop(ctx);
                    Clipboard.setData(ClipboardData(text: message.text!));
                    Get.snackbar(
                      'Copied',
                      'Message copied',
                      duration: const Duration(seconds: 1),
                      snackPosition: SnackPosition.BOTTOM,
                    );
                  },
                ),
              if (message.isSentByMe && !message.isUploading) ...[
                ListTile(
                  leading: const Icon(Icons.edit_outlined),
                  title: const Text('Edit'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _showEditDialog(context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete_outline),
                  title: const Text('Delete for Me'),
                  onTap: () {
                    Navigator.pop(ctx);
                    Get.find<ChatController>().deleteMessageForMe(message.id);
                  },
                ),
                ListTile(
                  leading: Icon(Icons.delete_forever, color: Colors.red.shade400),
                  title: Text(
                    'Delete for Everyone',
                    style: TextStyle(color: Colors.red.shade400),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    Get.find<ChatController>().deleteMessageForEveryone(message.id);
                  },
                ),
              ] else if (!message.isSentByMe) ...[
                ListTile(
                  leading: const Icon(Icons.delete_outline),
                  title: const Text('Delete for Me'),
                  onTap: () {
                    Navigator.pop(ctx);
                    Get.find<ChatController>().deleteMessageForMe(message.id);
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _showEditDialog(BuildContext context) {
    final controller = TextEditingController(text: message.text ?? '');
    Get.dialog(
      AlertDialog(
        title: const Text('Edit Message'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 4,
          decoration: const InputDecoration(hintText: 'Update your message'),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              final text = controller.text.trim();
              if (text.isEmpty) return;
              Get.back();
              await Get.find<ChatController>().editMessage(message.id, text);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Widget _buildSentBubble(BuildContext context) {
    final resolvedImageUrl = ProfileController.resolveAvatarUrl(message.imageUrl);
    final resolvedAudioUrl = ProfileController.resolveAvatarUrl(message.audioUrl);
    final hasImage = resolvedImageUrl.isNotEmpty;
    final hasAudio = resolvedAudioUrl.isNotEmpty;
    final hasText = message.text != null && message.text!.isNotEmpty;
    final hasSticker = message.mediaType == 'sticker' && (message.stickerUrl?.isNotEmpty ?? false);

    // Stickers render without bubble chrome (WhatsApp-style)
    if (hasSticker) {
      return GestureDetector(
        onTap: message.isFailed ? () => _showFailedActions(context) : null,
        onLongPress: () => _showMessageActions(context),
        child: Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: EdgeInsets.only(left: 60.w, bottom: 8.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _buildSticker(120.w),
                SizedBox(height: 2.h),
                _buildMetaRow(context, isSentByMe: true),
              ],
            ),
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: message.isFailed ? () => _showFailedActions(context) : null,
      onLongPress: () => _showMessageActions(context),
      child: Align(
        alignment: Alignment.centerRight,
        child: Container(
        margin: EdgeInsets.only(left: 60.w, bottom: 8.h),
        constraints: BoxConstraints(maxWidth: 280.w),
        decoration: BoxDecoration(
          color: const Color(0xFF0084FE),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(18.r),
            topRight: Radius.circular(18.r),
            bottomLeft: Radius.circular(18.r),
            bottomRight: Radius.circular(4.r),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(18.r),
            topRight: Radius.circular(18.r),
            bottomLeft: Radius.circular(18.r),
            bottomRight: Radius.circular(4.r),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. Image section (flush to bubble borders)
              if (hasImage) ...[
                GestureDetector(
                  onTap: () => FullScreenImageViewer.show(context, imageUrl: resolvedImageUrl),
                  child: CachedNetworkImage(
                    imageUrl: resolvedImageUrl,
                    width: 280.w,
                    height: 200.h,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Shimmer.fromColors(
                      baseColor: Colors.white24,
                      highlightColor: Colors.white38,
                      child: Container(
                        width: 280.w,
                        height: 200.h,
                        color: Colors.white24,
                      ),
                    ),
                    errorWidget: (context, url, error) => Container(
                      width: 280.w,
                      height: 140.h,
                      color: Colors.white12,
                      child: Center(
                        child: Icon(Icons.broken_image, color: Colors.white70, size: 36.r),
                      ),
                    ),
                  ),
                ),
              ],

              // 2. Audio Voice Note section
              if (hasAudio) ...[
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                  child: VoiceNotePlayer(
                    audioUrl: resolvedAudioUrl,
                    initialDurationSeconds: message.audioDuration,
                    isSentByMe: true,
                    localPath: message.localAudioPath,
                    waveform: message.waveform,
                  ),
                ),
              ] else if (message.isFailed &&
                  message.localAudioPath != null &&
                  message.localAudioPath!.isNotEmpty) ...[
                // A voice note that did not go out: say so (the bubble used to be empty)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.mic_off_rounded, size: 18.r, color: Colors.white70),
                      SizedBox(width: 8.w),
                      Flexible(
                        child: Text(
                          'Voice note not sent${message.audioDuration != null ? " (${message.audioDuration}s)" : ""}. Tap to retry.',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 13.sp,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (message.isUploading &&
                  message.localAudioPath != null &&
                  message.localAudioPath!.isNotEmpty) ...[
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 18.r,
                        height: 18.r,
                        child: const CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white70,
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Text(
                        'Sending voice note… ${message.audioDuration != null ? "${message.audioDuration}s" : ""}',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 13.sp,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // 3. Text & Meta section
              Padding(
                padding: EdgeInsets.only(
                  left: 14.w,
                  right: 14.w,
                  top: (hasImage || hasAudio) ? 6.h : 10.h,
                  bottom: 8.h,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (hasText)
                      Padding(
                        padding: EdgeInsets.only(bottom: 4.h),
                        child: Text(
                          message.text!,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14.5.sp,
                            height: 1.35,
                          ),
                        ),
                      ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildMetaRow(context, isSentByMe: true),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildReceivedBubble(BuildContext context, dynamic colors) {
    final resolvedImageUrl = ProfileController.resolveAvatarUrl(message.imageUrl);
    final resolvedAudioUrl = ProfileController.resolveAvatarUrl(message.audioUrl);
    final hasImage = resolvedImageUrl.isNotEmpty;
    final hasAudio = resolvedAudioUrl.isNotEmpty;
    final hasText = message.text != null && message.text!.isNotEmpty;
    final hasSticker = message.mediaType == 'sticker' && (message.stickerUrl?.isNotEmpty ?? false);

    if (hasSticker) {
      return GestureDetector(
        onLongPress: () => _showMessageActions(context),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: EdgeInsets.only(right: 60.w, bottom: 8.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSticker(120.w),
                SizedBox(height: 2.h),
                _buildMetaRow(context, isSentByMe: false),
              ],
            ),
          ),
        ),
      );
    }

    return GestureDetector(
      onLongPress: () => _showMessageActions(context),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
        margin: EdgeInsets.only(right: 60.w, bottom: 8.h),
        constraints: BoxConstraints(maxWidth: 280.w),
        decoration: BoxDecoration(
          color: colors.inputBackground,
          border: Border.all(color: colors.border.withValues(alpha: 0.6), width: 0.5),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(18.r),
            topRight: Radius.circular(18.r),
            bottomRight: Radius.circular(18.r),
            bottomLeft: Radius.circular(4.r),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(18.r),
            topRight: Radius.circular(18.r),
            bottomRight: Radius.circular(18.r),
            bottomLeft: Radius.circular(4.r),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. Image section
              if (hasImage) ...[
                GestureDetector(
                  onTap: () => FullScreenImageViewer.show(context, imageUrl: resolvedImageUrl),
                  child: CachedNetworkImage(
                    imageUrl: resolvedImageUrl,
                    width: 280.w,
                    height: 200.h,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Shimmer.fromColors(
                      baseColor: colors.border.withValues(alpha: 0.5),
                      highlightColor: colors.border,
                      child: Container(
                        width: 280.w,
                        height: 200.h,
                        color: colors.border,
                      ),
                    ),
                    errorWidget: (context, url, error) => Container(
                      width: 280.w,
                      height: 140.h,
                      color: colors.border.withValues(alpha: 0.4),
                      child: Center(
                        child: Icon(Icons.broken_image, color: colors.textSecondary, size: 36.r),
                      ),
                    ),
                  ),
                ),
              ],

              // 2. Audio section
              if (hasAudio) ...[
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                  child: VoiceNotePlayer(
                    audioUrl: resolvedAudioUrl,
                    initialDurationSeconds: message.audioDuration,
                    isSentByMe: false,
                    waveform: message.waveform,
                  ),
                ),
              ],

              // 3. Text & Meta section
              Padding(
                padding: EdgeInsets.only(
                  left: 14.w,
                  right: 14.w,
                  top: (hasImage || hasAudio) ? 6.h : 10.h,
                  bottom: 8.h,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hasText)
                      Padding(
                        padding: EdgeInsets.only(bottom: 4.h),
                        child: Text(
                          message.text!,
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 14.5.sp,
                            height: 1.35,
                          ),
                        ),
                      ),
                    _buildMetaRow(context, isSentByMe: false),
                  ],
                ),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }
}
