import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/core/format/date.dart';

void main() {
  final now = DateTime(2026, 11, 20, 15); // a Friday

  test('formatDayLabel', () {
    expect(formatDayLabel(DateTime(2026, 11, 20, 1), now), 'Today');
    expect(formatDayLabel(DateTime(2026, 11, 19, 23), now), 'Yesterday');
    expect(formatDayLabel(DateTime(2026, 11, 17), now), 'Tue, 17 Nov');
    expect(formatDayLabel(DateTime(2025, 12, 31), now), '31 Dec 2025');
  });

  test('formatTime uses 12-hour clock', () {
    expect(formatTime(DateTime(2026, 1, 1, 0, 5)), '12:05 AM');
    expect(formatTime(DateTime(2026, 1, 1, 13, 10)), '1:10 PM');
    expect(formatTime(DateTime(2026, 1, 1, 12)), '12:00 PM');
  });

  test('formatMonth and formatDateTime', () {
    expect(formatMonth(now), 'November');
    expect(
      formatDateTime(DateTime(2026, 11, 17, 13, 5)),
      '17 Nov 2026, 1:05 PM',
    );
  });

  test('greetingFor', () {
    expect(greetingFor(DateTime(2026, 1, 1, 8)), 'Good morning');
    expect(greetingFor(DateTime(2026, 1, 1, 12)), 'Good afternoon');
    expect(greetingFor(DateTime(2026, 1, 1, 19)), 'Good evening');
    expect(greetingFor(DateTime(2026, 1, 1, 23)), 'Hello');
    expect(greetingFor(DateTime(2026, 1, 1, 3)), 'Hello');
  });
}
