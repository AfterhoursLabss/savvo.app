import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/month_cycle.dart';
import 'package:savvo/features/insights/report_period.dart';

void main() {
  final now = DateTime(2026, 11, 20, 15); // Friday

  test('week starts on Monday', () {
    expect(ReportPeriod.week.rangeAround(now), (
      DateTime(2026, 11, 16),
      DateTime(2026, 11, 23),
    ));
  });

  test('month and year', () {
    expect(ReportPeriod.month.rangeAround(now), (
      DateTime(2026, 11),
      DateTime(2026, 12),
    ));
    expect(ReportPeriod.year.rangeAround(now), (
      DateTime(2026),
      DateTime(2027),
    ));
  });

  test('December rolls into next year', () {
    expect(
      ReportPeriod.month.rangeAround(DateTime(2026, 12, 5)).$2,
      DateTime(2027),
    );
  });

  test('previous period', () {
    expect(ReportPeriod.month.previousRangeAround(now), (
      DateTime(2026, 10),
      DateTime(2026, 11),
    ));
    expect(
      ReportPeriod.week.previousRangeAround(now).$1,
      DateTime(2026, 11, 9),
    );
    expect(ReportPeriod.year.previousLabel, 'last year');
  });

  test('shift and titles for navigation', () {
    const m = ReportPeriod.month;
    expect(m.shift(now, -1), DateTime(2026, 10));
    expect(m.shift(now, -11), DateTime(2025, 12));
    expect(m.title(now, now), 'This month');
    expect(m.title(m.shift(now, -1), now), 'Last month');
    expect(m.title(m.shift(now, -2), now), 'September 2026');
    expect(ReportPeriod.year.title(DateTime(2025), now), 'Last year');
    expect(ReportPeriod.year.title(DateTime(2024), now), '2024');
    expect(
      ReportPeriod.week.title(ReportPeriod.week.shift(now, -2), now),
      '2–8 Nov',
    );
  });

  test('month follows a salary-day cycle', () {
    const cycle = MonthCycle(25);
    final now = DateTime(2026, 11, 30, 10);
    expect(ReportPeriod.month.rangeAround(now, cycle: cycle), (
      DateTime(2026, 11, 25),
      DateTime(2026, 12, 25),
    ));
    const m = ReportPeriod.month;
    expect(m.title(now, now, cycle: cycle), 'This cycle');
    expect(
      m.title(m.shift(now, -1, cycle: cycle), now, cycle: cycle),
      'Last cycle',
    );
    expect(
      m.title(m.shift(now, -2, cycle: cycle), now, cycle: cycle),
      '25 Sep – 24 Oct',
    );
  });
}
