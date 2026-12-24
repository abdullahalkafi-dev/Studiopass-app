import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shimmer/shimmer.dart';
import 'package:studiopass/core/models/message_model.dart';
import 'package:studiopass/core/services/shared_prefs.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/theme/chat_style.dart';
import 'package:studiopass/core/widgets/full_screen_image_viewer.dart';
import 'package:studiopass/features/profile/controllers/profile_controller.dart';
import 'package:studiopass/features/chat/controllers/chat_controller.dart';
import 'package:studiopass/core/utils/station_status_link.dart';
import 'status_quote_strip.dart';
import 'voice_note_player.dart';

/// One message in the chat timeline. Compact WhatsApp-style bubble: the time (and ticks) sit inside the
/// bubble, on the last line of a short text; the corner "tail" is drawn only on the first bubble of a group.
class ChatBubble extends StatelessWidget {
  final MessageModel message;

  /// First message of a run from the same sender: gets the tail and a little more space above
  final bool isFirstInGroup;

  /// The station logo, for the station's voice notes
  final String? stationLogo;

  const ChatBubble({super.key, required this.message, this.isFirstInGroup = true, this.stationLogo});

  String _formatTime(DateTime time) {
    final t = time.toLocal();
    final h = t.hour;
    final m = t.minute.toString().padLeft(2, '0');
    final period = h >= 12 ? 'PM' : 'AM';
    final h12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '$h12:$m $period';
  }

  /// The listener's own photo (for their voice notes)
  static String? _ownAvatar() {
    String? raw;
    if (Get.isRegistered<ProfileController>()) {
      raw = Get.find<ProfileController>().userProfile.value?.avatar;
    }
    raw ??= SharedPrefs.getUserData()?['avatar']?.toString();
    final resolved = ProfileController.resolveAvatarUrl(raw);
    return resolved.isEmpty ? null : resolved;
  }

  /// The server only lets a listener edit TEXT messages within this time of sending (MESSAGE_EDIT_WINDOW_MINUTES, 15).
  static const Duration _editWindow = Duration(minutes: 15);

  bool get _canEdit {
    if (!message.isSentByMe || message.isUploading || message.isFailed || message.deletedForEveryone) return false;
    if (message.id.startsWith('temp_')) return false;
    final hasMedia = (message.imageUrl?.isNotEmpty ?? false) ||
        (message.audioUrl?.isNotEmpty ?? false) ||
        (message.stickerUrl?.isNotEmpty ?? false) ||
        (message.mediaType != null && message.mediaType != 'text');
    if (hasMedia) return false;
    if (message.text == null || message.text!.trim().isEmpty) return false;
    return DateTime.now().difference(message.timestamp) <= _editWindow;
  }

  /// Client corners: rounded everywhere except the bottom corner on the sender's side
  BorderRadius _radius(bool mine) {
    final big = Radius.circular(ChatStyle.bubbleRadius.r);
    final tail = Radius.circular(ChatStyle.bubbleTail.r);
    return mine
        ? BorderRadius.only(topLeft: big, topRight: big, bottomLeft: big, bottomRight: tail)
        : BorderRadius.only(topLeft: big, topRight: big, bottomLeft: tail, bottomRight: big);
  }

  @override
  Widget build(BuildContext context) {
    final style = ChatStyle.of(context);
    final mine = message.isSentByMe;
    final maxWidth = MediaQuery.sizeOf(context).width * 0.78;

    Widget content;
    var bubbled = true;
    if (message.deletedForEveryone) {
      content = _deletedContent(context, style, mine);
    } else if (message.mediaType == 'sticker' && (message.stickerUrl?.isNotEmpty ?? false)) {
      bubbled = false;
      content = _stickerContent(context, style, mine);
    } else {
      content = _messageContent(context, style, mine, maxWidth);
      final quote = message.replyToStatus;
      if (quote != null) content = _withStatusQuote(content, quote, mine);
    }

    final body = bubbled
        ? Container(
            constraints: BoxConstraints(maxWidth: maxWidth),
            decoration: BoxDecoration(
              gradient: mine ? style.sentGradient : style.receivedGradient,
              borderRadius: _radius(mine),
              border: Border.all(color: mine ? style.sentBorder : style.receivedBorder),
              boxShadow: style.bubbleShadow,
            ),
            child: ClipRRect(borderRadius: _radius(mine), child: content),
          )
        : content;

    return GestureDetector(
      onTap: message.isFailed ? () => _showFailedActions(context) : null,
      onLongPress: message.deletedForEveryone ? null : () => _showMessageActions(context),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: Padding(
          padding: EdgeInsets.only(top: isFirstInGroup ? 9.h : 4.h),
          child: body,
        ),
      ),
    );
  }

  /// Under a status strip the bubble is wider than the text: text on the left, time on its own line at the right
  Widget _quotedText(BuildContext context, ChatStyle style, bool mine, Color textColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(message.text ?? '', style: TextStyle(color: textColor, fontSize: 15.sp, height: 1.4)),
        Align(alignment: Alignment.centerRight, child: _meta(context, style, mine)),
      ],
    );
  }

  Widget _withStatusQuote(Widget content, StatusQuote quote, bool mine) {
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StatusQuoteStrip(quote: quote, mine: mine, onTap: message.isFailed ? null : () => _openQuotedStatus(quote)),
        content,
      ],
    );
    // As wide as the longer of the two; a voice note or photo already has its own width
    return _isPlainText ? IntrinsicWidth(child: column) : column;
  }

  bool get _isPlainText =>
      !(message.imageUrl?.isNotEmpty ?? false) &&
      !(message.audioUrl?.isNotEmpty ?? false) &&
      !(message.localAudioPath?.isNotEmpty ?? false);

  Future<void> _openQuotedStatus(StatusQuote quote) async {
    final chat = Get.isRegistered<ChatController>() ? Get.find<ChatController>() : null;
    // Replies that arrive while the status covers the chat are not read yet
    chat?.setChatCovered(true);
    await StationStatusLink.openStatus(
      message.conversationId,
      quote.statusId,
      stationActive: chat?.activeStationActive.value ?? false,
    );
    chat?.setChatCovered(false);
  }

  // ─── Pieces ────────────────────────────────────────────────────────────────

  /// Time, "Edited" and (for own messages) the send state, in the bubble's corner
  Widget _meta(BuildContext context, ChatStyle style, bool mine, {Color? color}) {
    final c = color ?? (mine ? style.sentMeta : style.receivedMeta);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (message.isEdited) ...[
          Text('Edited', style: TextStyle(color: c, fontSize: 11.sp, fontStyle: FontStyle.italic)),
          SizedBox(width: 4.w),
        ],
        Text(_formatTime(message.timestamp), style: TextStyle(color: c, fontSize: 12.sp)),
        if (mine) ...[
          SizedBox(width: 4.w),
          if (message.isFailed)
            Icon(LucideIcons.circleAlert, size: 14.r, color: ChatStyle.failed)
          else if (message.id.startsWith('temp_'))
            Icon(LucideIcons.clock, size: 13.r, color: c)
          else
            Icon(LucideIcons.checkCheck, size: 15.r, color: message.isRead ? style.readTick : c),
        ],
      ],
    );
  }

  /// [onBubble]: drawn on a (blue) bubble, where white reads better than red; a bare sticker keeps the red
  Widget _failedHint(ChatStyle style, {bool onBubble = true}) {
    return Padding(
      padding: EdgeInsets.only(top: 2.h),
      child: Text(
        'Not sent · tap to retry',
        style: TextStyle(
          color: onBubble ? Colors.white : ChatStyle.failed,
          fontSize: 11.5.sp,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _deletedContent(BuildContext context, ChatStyle style, bool mine) {
    final c = mine ? style.sentMeta : style.receivedMeta;
    return Padding(
      padding: EdgeInsets.fromLTRB(13.w, 9.h, 11.w, 8.h),
      child: Wrap(
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: 8.w,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.ban, size: 14.r, color: c),
              SizedBox(width: 5.w),
              Text('This message was deleted',
                  style: TextStyle(color: c, fontSize: 15.sp, fontStyle: FontStyle.italic)),
            ],
          ),
          _meta(context, style, mine),
        ],
      ),
    );
  }

  Widget _stickerContent(BuildContext context, ChatStyle style, bool mine) {
    final path = message.stickerUrl ?? '';
    final size = 120.w;
    Widget sticker;
    if (path.startsWith('assets/')) {
      sticker = SvgPicture.asset(path, width: size, height: size, fit: BoxFit.contain);
    } else if (path.startsWith('/stickers/')) {
      // API-relative /stickers/heart.svg → the same sticker bundled in the app
      sticker = SvgPicture.asset('assets/stickers/${path.split('/').last}', width: size, height: size);
    } else {
      sticker = SvgPicture.network(path, width: size, height: size, fit: BoxFit.contain);
    }
    return Column(
      crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        sticker,
        SizedBox(height: 2.h),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
          decoration: BoxDecoration(
            color: style.chip,
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(color: style.chipBorder),
            boxShadow: style.bubbleShadow,
          ),
          child: _meta(context, style, mine, color: style.receivedMeta),
        ),
        if (message.isFailed) _failedHint(style, onBubble: false),
      ],
    );
  }

  Widget _messageContent(BuildContext context, ChatStyle style, bool mine, double maxWidth) {
    final resolvedImageUrl = ProfileController.resolveAvatarUrl(message.imageUrl);
    final resolvedAudioUrl = ProfileController.resolveAvatarUrl(message.audioUrl);
    final hasImage = resolvedImageUrl.isNotEmpty;
    final hasAudio = resolvedAudioUrl.isNotEmpty;
    final hasText = message.text != null && message.text!.trim().isNotEmpty;
    final textColor = mine ? style.sentText : style.receivedText;
    final hasLocalVoice = message.localAudioPath != null && message.localAudioPath!.isNotEmpty;

    // Voice note: the player draws the time in its own bottom row
    if (hasAudio) {
      return Padding(
        padding: EdgeInsets.fromLTRB(12.w, 11.h, 12.w, 8.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            VoiceNotePlayer(
              audioUrl: resolvedAudioUrl,
              initialDurationSeconds: message.audioDuration,
              isSentByMe: mine,
              localPath: message.localAudioPath,
              waveform: message.waveform,
              avatarUrl: mine ? _ownAvatar() : stationLogo,
              avatarFallbackIcon: mine ? Icons.person : Icons.radio,
              meta: _meta(context, style, mine),
            ),
            if (message.isFailed) _failedHint(style),
          ],
        ),
      );
    }

    // Own voice note that is still uploading, or never went out
    if (mine && hasLocalVoice && (message.isUploading || message.isFailed)) {
      final secs = message.audioDuration != null ? ' (${message.audioDuration}s)' : '';
      return Padding(
        padding: EdgeInsets.fromLTRB(13.w, 10.h, 11.w, 8.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (message.isFailed)
                  Icon(LucideIcons.micOff, size: 18.r, color: style.sentMeta)
                else
                  SizedBox(
                    width: 16.r,
                    height: 16.r,
                    child: CircularProgressIndicator(strokeWidth: 2, color: style.sentMeta),
                  ),
                SizedBox(width: 8.w),
                Flexible(
                  child: Text(
                    message.isFailed ? 'Voice note not sent$secs. Tap to retry.' : 'Sending voice note$secs…',
                    style: TextStyle(color: style.sentText, fontSize: 15.sp),
                  ),
                ),
              ],
            ),
            SizedBox(height: 3.h),
            _meta(context, style, mine),
          ],
        ),
      );
    }

    final children = <Widget>[];
    if (hasImage) {
      final imageWidth = maxWidth - 6.r - 2; // inside the 3 px frame and the 1 px border
      children.add(
        Stack(
          children: [
            GestureDetector(
              onTap: () => FullScreenImageViewer.show(context, imageUrl: resolvedImageUrl),
              child: Padding(
                padding: EdgeInsets.all(3.r),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(13.r),
                  child: CachedNetworkImage(
                    imageUrl: resolvedImageUrl,
                    width: imageWidth,
                    height: 220.h,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Shimmer.fromColors(
                      baseColor: textColor.withValues(alpha: 0.12),
                      highlightColor: textColor.withValues(alpha: 0.22),
                      child: Container(width: imageWidth, height: 220.h, color: Colors.white24),
                    ),
                    errorWidget: (context, url, error) => Container(
                      width: imageWidth,
                      height: 140.h,
                      color: textColor.withValues(alpha: 0.08),
                      child: Center(child: Icon(Icons.broken_image_rounded, color: textColor, size: 36.r)),
                    ),
                  ),
                ),
              ),
            ),
            // A photo without text carries the time on a small dark chip over its corner
            if (!hasText)
              Positioned(
                right: 10.w,
                bottom: 9.h,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 2.h),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: _meta(context, style, mine, color: Colors.white),
                ),
              ),
          ],
        ),
      );
    }

    if (hasText || !hasImage) {
      children.add(
        Padding(
          padding: EdgeInsets.fromLTRB(13.w, hasImage ? 6.h : 9.h, 11.w, 8.h),
          // Short text: the time sits on the same line; long text: it drops to the right of the last line
          child: message.replyToStatus != null && !hasImage
              ? _quotedText(context, style, mine, textColor)
              : Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 10.w,
            runSpacing: 2.h,
            children: [
              Text(
                message.text ?? '',
                style: TextStyle(color: textColor, fontSize: 15.sp, height: 1.4),
              ),
              Padding(
                padding: EdgeInsets.only(bottom: 1.h),
                child: _meta(context, style, mine),
              ),
            ],
          ),
        ),
      );
    }

    if (message.isFailed) {
      children.add(Padding(
        padding: EdgeInsets.only(right: 11.w, bottom: 8.h),
        child: _failedHint(style),
      ));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }

  // ─── Actions ───────────────────────────────────────────────────────────────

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
        final canEdit = _canEdit;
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
                if (canEdit)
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
}
