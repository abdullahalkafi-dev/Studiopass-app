import 'package:flutter_test/flutter_test.dart';
import 'package:studiopass/core/models/message_model.dart';
import 'package:studiopass/core/models/station_call_model.dart';
import 'package:studiopass/features/chat/utils/chat_timeline.dart';

MessageModel msg(String id, DateTime t, {bool mine = true, String? show}) => MessageModel(
      id: id,
      conversationId: 's1',
      senderId: mine ? 'user' : 'station',
      text: id,
      timestamp: t,
      isSentByMe: mine,
      showName: show,
    );

List<String> describe(List<TimelineItem> items) => items.map((i) {
      if (i is TimelineSection) return '== ${i.label}${i.isLive ? ' (live)' : ''}';
      if (i is TimelineCall) return 'call ${i.call.status}';
      final m = i as TimelineMessage;
      return '${m.message.isSentByMe ? 'me' : 'st'} ${m.message.id}${m.isFirstInGroup ? ' *' : ''}';
    }).toList();

void main() {
  final now = DateTime(2026, 11, 5, 15, 0);

  test('a new line when the show changes on the same day; runs from one side are grouped', () {
    final items = buildChatTimeline(
      messages: [
        msg('a', DateTime(2026, 11, 5, 8, 0), show: 'Morning Drive'),
        msg('b', DateTime(2026, 11, 5, 8, 1), show: 'Morning Drive'),
        msg('c', DateTime(2026, 11, 5, 8, 2), mine: false, show: 'Morning Drive'),
        msg('d', DateTime(2026, 11, 5, 14, 0), show: 'Afternoon Groove'),
      ],
      calls: const [],
      isChannel: false,
      now: now,
      liveShowName: 'Afternoon Groove',
    );
    expect(describe(items), [
      '== Today · Morning Drive',
      'me a *',
      'me b',
      'st c *',
      '== Today · Afternoon Groove (live)',
      'me d *',
    ]);
  });

  test('calls sit between the messages in time order, under their show', () {
    final items = buildChatTimeline(
      messages: [
        msg('a', DateTime(2026, 11, 4, 8, 0), show: 'Morning Drive'),
        msg('b', DateTime(2026, 11, 4, 8, 30), show: 'Morning Drive'),
      ],
      calls: [
        StationCallModel(id: 'c1', status: 'completed', startedAt: DateTime(2026, 11, 4, 8, 10), durationSeconds: 120, showName: 'Morning Drive'),
      ],
      isChannel: false,
      now: now,
    );
    expect(describe(items), ['== Yesterday · Morning Drive', 'me a *', 'call completed', 'me b *']);
  });

  test('outside a show: Off air; a message still being sent belongs to the live show', () {
    final items = buildChatTimeline(
      messages: [
        msg('a', DateTime(2026, 11, 5, 2, 0)),
        msg('temp_x', DateTime(2026, 11, 5, 14, 30)),
      ],
      calls: const [],
      isChannel: false,
      now: now,
      liveShowName: 'Afternoon Groove',
    );
    expect(describe(items), ['== Today · Off air', 'me a *', '== Today · Afternoon Groove (live)', 'me temp_x *']);
  });

  test('channels have no shows: the line shows the day only', () {
    final items = buildChatTimeline(
      messages: [msg('a', DateTime(2026, 10, 30, 9, 0), show: 'X'), msg('b', DateTime(2026, 11, 5, 9, 0))],
      calls: const [],
      isChannel: true,
      now: now,
    );
    expect(describe(items), ['== Friday', 'me a *', '== Today', 'me b *']);
  });

  test('day labels: today, yesterday, weekday, date, other year', () {
    expect(chatDayLabel(DateTime(2026, 11, 5, 23, 59), now), 'Today');
    expect(chatDayLabel(DateTime(2026, 11, 4, 0, 1), now), 'Yesterday');
    expect(chatDayLabel(DateTime(2026, 11, 1), now), 'Sunday');
    expect(chatDayLabel(DateTime(2026, 10, 20), now), '20 Oct');
    expect(chatDayLabel(DateTime(2025, 12, 31), now), '31 Dec 2025');
  });

  test('the day follows the phone clock, not UTC', () {
    // 22:30 UTC on the 4th is the 5th in Uganda (UTC+3); the line uses local time
    final utc = DateTime.utc(2026, 11, 4, 22, 30);
    final items = buildChatTimeline(messages: [msg('a', utc, show: 'Night')], calls: const [], isChannel: false, now: now);
    final local = utc.toLocal();
    expect((items.first as TimelineSection).label.startsWith(chatDayLabel(local, now)), isTrue);
  });

  test('call card summary', () {
    StationCallModel c(String s, [int? d]) => StationCallModel(id: 'x', status: s, startedAt: now, durationSeconds: d);
    expect(c('completed', 45).summary, '45 sec');
    expect(c('completed', 130).summary, '2 min');
    expect(c('cancelled').summary, 'Cancelled · refunded');
    expect(c('missed').summary, 'Missed · refunded');
    expect(c('queued').summary, 'Waiting…');
  });
}
