import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:studiopass/core/models/status_model.dart';
import 'package:studiopass/core/theme/app_colors.dart';
import 'package:studiopass/core/utils/app_time.dart';

/// "Reply to status" at the bottom of the viewer: the field with its send button, and one line under it with
/// the cost (or what went wrong). Off air the field is replaced by the time of the next show: nothing can be
/// sent, so nothing is charged.
class StatusReplyBar extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;

  /// Null while it loads or when it could not be checked
  final StatusReplyInfo? info;
  final bool sending;
  final String? error;
  final VoidCallback onSend;

  const StatusReplyBar({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.info,
    required this.sending,
    required this.error,
    required this.onSend,
  });

  /// "Uses 1 credit · goes to Morning Drive"
  static String costNote(StatusReplyInfo? info) {
    final cost = info?.cost ?? 1;
    final show = info?.showName;
    final price = 'Uses $cost ${cost == 1 ? 'credit' : 'credits'}';
    return show != null && show.isNotEmpty ? '$price · goes to $show' : price;
  }

  /// "Next show: Morning Drive, Tomorrow, 6:00 AM"
  static String offAirNote(StatusReplyInfo info, {DateTime? now}) {
    final startsAt = info.nextShowStartsAt;
    if (startsAt == null) return 'You can reply when a show is on air.';
    final name = info.nextShowName;
    final when = formatDayTime(startsAt, now: now);
    return name != null && name.isNotEmpty ? 'Next show: $name, $when' : 'Next show: $when';
  }

  BoxDecoration _pane(bool strong) => BoxDecoration(
        color: Colors.black.withValues(alpha: strong ? 0.55 : 0.38),
        borderRadius: BorderRadius.circular(23.r),
        border: Border.all(color: Colors.white.withValues(alpha: strong ? 0.55 : 0.32)),
      );

  @override
  Widget build(BuildContext context) {
    final offAir = info;
    if (offAir != null && offAir.isOffAir) {
      return Container(
        width: double.infinity,
        constraints: BoxConstraints(minHeight: 46.h),
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        decoration: _pane(false),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Off air, replies are closed',
              style: TextStyle(color: Colors.white, fontSize: 14.sp, fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 2.h),
            Text(
              offAirNote(offAir),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12.5.sp),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        ListenableBuilder(
          listenable: focusNode,
          builder: (context, child) => Container(
            constraints: BoxConstraints(minHeight: 46.h),
            padding: EdgeInsets.only(left: 16.w, right: 4.w),
            decoration: _pane(focusNode.hasFocus),
            child: child,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  readOnly: sending,
                  minLines: 1,
                  maxLines: 4,
                  maxLength: 1600,
                  keyboardType: TextInputType.text,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.send,
                  // Keep the keyboard until the answer is known: the default closes it at once
                  onEditingComplete: () {},
                  onSubmitted: (_) => onSend(),
                  cursorColor: AppColors.primary,
                  style: TextStyle(color: Colors.white, fontSize: 15.sp, height: 1.3),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: false,
                    counterText: '',
                    contentPadding: EdgeInsets.symmetric(vertical: 11.h),
                    hintText: 'Reply to status',
                    hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 15.sp),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
              ),
              SizedBox(width: 6.w),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, value, _) => _sendButton(enabled: value.text.trim().isNotEmpty),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(16.w, 5.h, 8.w, 0),
          child: Text(
            error ?? costNote(info),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: error != null ? const Color(0xFFFFC46B) : Colors.white.withValues(alpha: 0.8),
              fontSize: 12.sp,
              shadows: const [Shadow(blurRadius: 6, color: Colors.black)],
            ),
          ),
        ),
      ],
    );
  }

  Widget _sendButton({required bool enabled}) {
    return Semantics(
      button: true,
      enabled: enabled && !sending,
      label: sending ? 'Sending reply' : 'Send reply',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled && !sending ? onSend : null,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 160),
          opacity: enabled || sending ? 1 : 0.45,
          child: Container(
            width: 38.r,
            height: 38.r,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
            child: sending
                ? SizedBox(
                    width: 17.r,
                    height: 17.r,
                    child: const CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF021320)),
                  )
                : Icon(LucideIcons.sendHorizontal, size: 18.r, color: const Color(0xFF021320)),
          ),
        ),
      ),
    );
  }
}
