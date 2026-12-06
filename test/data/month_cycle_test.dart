import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/month_cycle.dart';

void main() {
  test('calendar months when the start day is 1', () {
    const c = MonthCycle();
    final now = DateTime(2026, 11, 30, 10);
    expect(c.startOf(now), DateTime(2026, 11));
    expect(c.endOf(now), DateTime(2026, 12));
    expect(c.label(now), 'November');
    expect(c.dayOf(now), 30);
    expect(c.lengthOf(now), 30);
  });

  test('salary-day cycles run from the start day to the day before', () {
    const c = MonthCycle(25);
    expect(c.startOf(DateTime(2026, 11, 30)), DateTime(2026, 11, 25));
    expect(c.startOf(DateTime(2026, 11, 24, 23)), DateTime(2026, 10, 25));
    expect(c.endOf(DateTime(2026, 11, 3)), DateTime(2026, 11, 25));
    expect(c.label(DateTime(2026, 11, 3)), '25 Oct – 24 Nov');
    expect(c.dayOf(DateTime(2026, 11, 3)), 10);
    expect(c.lengthOf(DateTime(2026, 11, 3)), 31);
    expect(c.shift(DateTime(2026, 1, 3), -1), DateTime(2025, 11, 25));
  });

  test('ordinals', () {
    expect([1, 2, 3, 4, 11, 12, 13, 21, 22, 23, 28].map(ordinal), [
      '1st', '2nd', '3rd', '4th', '11th', '12th', '13th', '21st', '22nd', //
      '23rd', '28th',
    ]);
  });
}
