import 'package:studiopass/core/models/message_model.dart';
import 'package:studiopass/core/models/station_call_model.dart';

/// One row of the chat timeline: a message, a call card, or a "day · show" line.
abstract class TimelineItem {
  const TimelineItem();
}

class TimelineSection extends TimelineItem {
  /// e.g. "Today · Afternoon Groove", "Yesterday · Off air", "4 Nov 2026" (channels have no shows)
  final String label;

  /// The show that is on air right now (the line gets a red dot)
  final bool isLive;
  const TimelineSection(this.label, {this.isLive = false});
}

class TimelineMessage extends TimelineItem {
  final MessageModel message;

  /// First of a run from the same side: the bubble gets its tail and more space above
  final bool isFirstInGroup;
  const TimelineMessage(this.message, {required this.isFirstInGroup});
}

class TimelineCall extends TimelineItem {
  final StationCallModel call;
  const TimelineCall(this.call);
}

const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "Today", "Yesterday", a weekday within the last week, else "4 Nov" (this year) or "4 Nov 2025".
String chatDayLabel(DateTime day, DateTime now) {
  final d = DateTime(day.year, day.month, day.day);
  final today = DateTime(now.year, now.month, now.day);
  final diff = today.difference(d).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  if (diff > 1 && diff < 7) return _weekdays[d.weekday - 1];
  final base = '${d.day} ${_months[d.month - 1]}';
  return d.year == now.year ? base : '$base ${d.year}';
}

/// Builds the timeline in time order (oldest first).
/// A new line starts whenever the local day or the show changes, so messages and calls of one show stay
/// together under "Today · Morning Drive". Messages sent outside a show go under "Off air"; channels have
/// no shows, so their lines show the day only. A message still being sent has no show from the server yet:
/// it belongs to [liveShowName], the show on air now.
List<TimelineItem> buildChatTimeline({
  required List<MessageModel> messages,
  required List<StationCallModel> calls,
  required bool isChannel,
  required DateTime now,
  String? liveShowName,
}) {
  final entries = <({DateTime time, MessageModel? message, StationCallModel? call})>[
    for (final m in messages) (time: m.timestamp.toLocal(), message: m, call: null),
    for (final c in calls) (time: c.startedAt.toLocal(), message: null, call: c),
  ]..sort((a, b) => a.time.compareTo(b.time));

  final out = <TimelineItem>[];
  String? lastKey;
  bool? lastSideMine; // side of the previous message bubble in the current run; null after a line or a card

  for (final e in entries) {
    String? show;
    if (!isChannel) {
      final m = e.message;
      show = m != null ? m.showName : e.call!.showName;
      if (m != null && (show == null || show.isEmpty) && m.isSentByMe && m.id.startsWith('temp_')) {
        show = liveShowName;
      }
      if (show != null && show.trim().isEmpty) show = null;
    }
    final dayKey = '${e.time.year}-${e.time.month}-${e.time.day}';
    final key = '$dayKey|${show ?? ''}';
    if (key != lastKey) {
      final dayLabel = chatDayLabel(e.time, now);
      final label = isChannel ? dayLabel : '$dayLabel · ${show ?? 'Off air'}';
      final isToday = chatDayLabel(e.time, now) == 'Today';
      out.add(TimelineSection(label, isLive: !isChannel && isToday && show != null && show == liveShowName));
      lastKey = key;
      lastSideMine = null;
    }

    final m = e.message;
    if (m != null) {
      final first = lastSideMine == null || lastSideMine != m.isSentByMe;
      out.add(TimelineMessage(m, isFirstInGroup: first));
      lastSideMine = m.isSentByMe;
    } else {
      out.add(TimelineCall(e.call!));
      lastSideMine = null;
    }
  }
  return out;
}
