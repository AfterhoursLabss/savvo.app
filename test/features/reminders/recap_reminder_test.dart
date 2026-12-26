import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/data/month_cycle.dart';
import 'package:savvo/features/insights/report_period.dart';
import 'package:savvo/features/recap/recap.dart';
import 'package:savvo/features/recap/weekly_designs.dart';
import 'package:savvo/features/reminders/recap_reminder.dart';
import 'package:savvo/features/reminders/reminder_taps.dart';

/// [count] made-up payments, one a day up to [last].
List<Transaction> _daily(int count, DateTime last) => [
  for (var i = 0; i < count; i++)
    Transaction(
      id: '$i',
      amountPaise: 12000 + i * 100,
      payee: 'Swiggy',
      category: Category.food,
      date: DateTime(last.year, last.month, last.day - i, 8),
    ),
];

void main() {
  // Friday of week 47, 16 – 22 November 2026.
  final friday = DateTime(2026, 11, 20, 12);

  test('a week comes out on Monday at ten', () {
    final notice = recapNotices(
      _daily(3, friday),
      now: friday,
      seen: {},
    ).single;
    expect(notice.period, ReportPeriod.week);
    expect(notice.at, DateTime(2026, 11, 23, 10));
    expect(notice.title, 'Your week 47 recap is ready');
    expect(
      notice.body,
      matches(r'^This one is an? .+\. Tap to see your week\.$'),
    );
    expect(notice.payload, 'recap:week:2026-11-16');
  });

  test('not when there is too little to show', () {
    expect(recapNotices(_daily(2, friday), now: friday, seen: {}), isEmpty);
    expect(recapNotices(const [], now: friday, seen: {}), isEmpty);
  });

  test('waits until ten on the day, unless it was opened by then', () {
    final list = _daily(5, DateTime(2026, 11, 22));
    List<DateTime> at(int hour, [Set<String> seen = const {}]) => [
      for (final n in recapNotices(
        list,
        now: DateTime(2026, 11, 23, hour),
        seen: seen,
      ))
        n.at,
    ];
    expect(at(8), [DateTime(2026, 11, 23, 10)]);
    expect(at(8, {'week-2026-11-16'}), isEmpty);
    expect(at(11), isEmpty);
  });

  test('two on one day: only the longer one', () {
    final notices = recapNotices(
      _daily(20, friday),
      now: friday,
      seen: {},
      cycle: const MonthCycle(23), // the next month starts on that Monday
    );
    expect(notices.single.title, 'Your November recap is ready');
    expect(notices.single.at, DateTime(2026, 11, 23, 10));
  });

  test('a month on its first day after, the year in mid-December', () {
    final now = DateTime(2026, 12, 9, 12);
    final notices = recapNotices(_daily(40, now), now: now, seen: {});
    expect(
      {for (final n in notices) n.title: n.at},
      {
        'Your 2026 recap is ready': DateTime(2026, 12, 15, 10),
        'Your December recap is ready': DateTime(2027, 1, 1, 10),
        'Your week 50 recap is ready': DateTime(2026, 12, 14, 10),
      },
    );
  });

  test('a tap finds the recap the words promised', () {
    final now = DateTime(2026, 12, 9, 12);
    final list = _daily(40, now);
    for (final notice in recapNotices(list, now: now, seen: {})) {
      final tap = ReminderTap.parse(notice.payload) as OpenRecap;
      final recap = Recap.of(
        list,
        period: tap.period,
        anchor: tap.day,
        now: notice.at,
      );
      expect(recap?.readyLine, notice.title);
      expect(
        RecapShelf.fresh(list, now: notice.at, seen: {})?.id,
        isNotNull,
        reason: 'Home mentions it too',
      );
    }
  });

  test('every weekly design has a name', () {
    expect(WeeklyDesigns.looks, hasLength(WeeklyDesigns.all.length));
  });
}
