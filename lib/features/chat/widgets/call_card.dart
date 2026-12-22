import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:studiopass/core/models/station_call_model.dart';
import 'package:studiopass/core/theme/chat_style.dart';

/// A listener's call with the station, shown in the chat between the messages (WhatsApp's call card).
/// Tapping it calls again (the screen only allows that during a live show).
class CallCard extends StatelessWidget {
  final StationCallModel call;
  final VoidCallback? onTap;

  const CallCard({super.key, required this.call, this.onTap});

  String _time(DateTime t) {
    final h = t.hour;
    final m = t.minute.toString().padLeft(2, '0');
    final h12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '$h12:$m ${h >= 12 ? 'PM' : 'AM'}';
  }

  @override
  Widget build(BuildContext context) {
    final style = ChatStyle.of(context);
    final connected = call.wasConnected;
    final iconColor = connected || call.status == 'queued' ? Colors.white : const Color(0xFFFFB4B8);
    // Large system text: the time goes on its own row so the status (e.g. "Missed · refunded") has the full width
    final bigText = MediaQuery.textScalerOf(context).scale(10) > 11;
    final timeText = Text(
      _time(call.startedAt),
      style: TextStyle(color: style.sentMeta, fontSize: 12.sp),
    );
    // Same shape as an own message bubble (client .bubble.mine)
    final radius = BorderRadius.only(
      topLeft: Radius.circular(ChatStyle.bubbleRadius.r),
      topRight: Radius.circular(ChatStyle.bubbleRadius.r),
      bottomLeft: Radius.circular(ChatStyle.bubbleRadius.r),
      bottomRight: Radius.circular(ChatStyle.bubbleTail.r),
    );

    return Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: EdgeInsets.only(top: 9.h),
        child: Semantics(
          button: onTap != null,
          label: 'Voice call, ${call.summary}, ${_time(call.startedAt)}',
          child: Material(
            type: MaterialType.transparency,
            child: Ink(
              decoration: BoxDecoration(
                gradient: style.sentGradient,
                borderRadius: radius,
                border: Border.all(color: style.sentBorder),
                boxShadow: style.bubbleShadow,
              ),
              child: InkWell(
                onTap: onTap,
                borderRadius: radius,
                child: Container(
                  width: 262.w,
                  padding: EdgeInsets.fromLTRB(11.w, 10.h, 12.w, 9.h),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40.r,
                            height: 40.r,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              connected || call.status == 'queued' ? LucideIcons.arrowUpRight : LucideIcons.phoneMissed,
                              size: 20.r,
                              color: iconColor,
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Voice call',
                                  style: TextStyle(color: style.sentText, fontSize: 15.sp, fontWeight: FontWeight.w500),
                                ),
                                SizedBox(height: 1.h),
                                Text(
                                  call.summary,
                                  style: TextStyle(color: style.sentMeta, fontSize: 13.sp),
                                ),
                              ],
                            ),
                          ),
                          if (!bigText) ...[
                            SizedBox(width: 10.w),
                            SizedBox(
                              height: 40.r,
                              child: Align(alignment: Alignment.bottomRight, child: timeText),
                            ),
                          ],
                        ],
                      ),
                      if (bigText)
                        Padding(
                          padding: EdgeInsets.only(top: 2.h),
                          child: timeText,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
