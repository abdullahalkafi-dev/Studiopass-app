import 'package:flutter_test/flutter_test.dart';
import 'package:studiopass/core/utils/app_time.dart';

void main() {
  // Local (not UTC) date-times: the test passes in any phone time zone
  final now = DateTime(2026, 11, 4, 15, 0);

  test('same day shows Today with the 12-hour clock', () {
    expect(formatDayTime(DateTime(2026, 11, 4, 12, 4), now: now), 'Today, 12:04 PM');
    expect(formatDayTime(DateTime(2026, 11, 4, 0, 5), now: now), 'Today, 12:05 AM');
    expect(formatDayTime(DateTime(2026, 11, 4, 9, 30), now: now), 'Today, 9:30 AM');
  });

  test('the day before shows Yesterday; older shows the date', () {
    expect(formatDayTime(DateTime(2026, 11, 3, 23, 59), now: now), 'Yesterday, 11:59 PM');
    expect(formatDayTime(DateTime(2026, 11, 2, 8, 0), now: now), '2 Nov, 8:00 AM');
  });

  test('the day after shows Tomorrow (next show times)', () {
    expect(formatDayTime(DateTime(2026, 11, 5, 6, 0), now: now), 'Tomorrow, 6:00 AM');
    expect(formatDayTime(DateTime(2026, 11, 6, 6, 0), now: now), '6 Nov, 6:00 AM');
  });

  test('a UTC timestamp is shown in the phone\'s own time, not as its raw UTC hour', () {
    final utc = DateTime.utc(2026, 11, 4, 6, 4);
    final local = utc.toLocal();
    final shown = formatDayTime(utc, now: local);
    final h = local.hour == 0 ? 12 : (local.hour > 12 ? local.hour - 12 : local.hour);
    expect(shown, 'Today, $h:04 ${local.hour >= 12 ? 'PM' : 'AM'}');
  });

  test('month boundary: the 1st compared with the 31st is Yesterday', () {
    expect(formatDayTime(DateTime(2026, 10, 31, 10, 0), now: DateTime(2026, 11, 1, 9, 0)), 'Yesterday, 10:00 AM');
  });
}
