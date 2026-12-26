import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/data/month_cycle.dart';
import 'package:savvo/features/insights/report_period.dart';
import 'package:savvo/features/recap/recap.dart';

void main() {
  var id = 0;
  Transaction pay(
    DateTime at,
    int rupees, {
    Category category = Category.food,
    bool counted = true,
    Direction direction = Direction.debit,
  }) => Transaction(
    id: '${id++}',
    amountPaise: rupees * 100,
    payee: 'Someone',
    category: category,
    date: at,
    direction: direction,
    excluded: !counted,
  );

  // Monday 14 to Sunday 20 December 2026.
  final now = DateTime(2026, 12, 21, 9);
  Recap? week(List<Transaction> list, {DateTime? at}) => Recap.of(
    list,
    period: ReportPeriod.week,
    anchor: DateTime(2026, 12, 15),
    now: at ?? now,
  );

  test('adds up only what counts as spending', () {
    final r = week([
      pay(DateTime(2026, 12, 14, 9), 300),
      pay(DateTime(2026, 12, 14, 20), 100, category: Category.travel),
      pay(DateTime(2026, 12, 20, 23, 59), 600),
      pay(DateTime(2026, 12, 16), 5000, counted: false),
      pay(DateTime(2026, 12, 16), 90000, direction: Direction.credit),
      pay(DateTime(2026, 12, 21), 700),
      pay(DateTime(2026, 12, 13), 700),
    ])!;
    expect(r.title, 'Week 51');
    expect(r.dates, '14 – 20 December 2026');
    expect(r.payments, 3);
    expect(r.paise, 100000);
    expect(r.top.category, Category.food);
    expect(r.top.share, 0.9);
    expect(r.biggestDay.day, DateTime(2026, 12, 20));
    expect(r.quietDays, 5);
    expect(r.longestQuiet, 5);
  });

  test('too few payments make no recap', () {
    expect(week([pay(DateTime(2026, 12, 14), 300)]), isNull);
    expect(week(const []), isNull);
  });

  test('days before the first payment are not days without spending', () {
    final r = week([
      for (final d in [17, 18, 20]) pay(DateTime(2026, 12, d, 9), 100),
    ])!;
    expect(r.known, [false, false, false, true, true, true, true]);
    expect(r.quietDays, 1);
  });

  test('compares only with a week that was logged from its first day', () {
    final these = [
      for (var i = 0; i < 4; i++) pay(DateTime(2026, 12, 14 + i, 9), 220),
    ];
    final last = [
      for (var i = 0; i < 4; i++) pay(DateTime(2026, 12, 8 + i, 9), 250),
    ];
    expect(week([...these, ...last])!.change, isNull);
    final earlier = pay(DateTime(2026, 12, 2), 10);
    expect(week([earlier, ...these, ...last])!.change, -12);
    // Not while the week is still going.
    expect(
      week([earlier, ...these, ...last], at: DateTime(2026, 12, 19))!.change,
      isNull,
    );
  });

  test('what does not fit is added up, so the parts make a whole', () {
    final r = week([
      for (final (i, c) in const [
        Category.food, Category.travel, Category.bills, //
        Category.fuel, Category.health,
      ].indexed)
        pay(DateTime(2026, 12, 14 + i, 9), 500 - i * 100, category: c),
    ])!;
    final (top, rest) = r.split(3);
    expect([for (final t in top) t.category], [Category.food, Category.travel]);
    expect(rest!.payments, 3);
    expect(rest.paise, 60000);
    expect(top.fold(rest.share, (a, t) => a + t.share), closeTo(1, 1e-9));
    expect(r.split(5).$2, isNull);
  });

  test('salary months are called after the month they mostly fall in', () {
    final list = [
      for (var i = 0; i < 400; i++) pay(DateTime(2026, 1, 1 + i, 9), 100),
    ];
    for (final day in const [1, 5, 15, 16, 25, 28]) {
      final cycle = MonthCycle(day);
      final months = [
        for (var m = 2; m <= 12; m++)
          Recap.of(
            list,
            period: ReportPeriod.month,
            anchor: DateTime(2026, m, day),
            now: DateTime(2027, 2),
            cycle: cycle,
          )!.month,
      ];
      expect(months.toSet().length, 11, reason: 'from the ${day}th');
    }
    final r = Recap.of(
      list,
      period: ReportPeriod.month,
      anchor: DateTime(2026, 12, 28),
      now: DateTime(2027, 2),
      cycle: const MonthCycle(25),
    )!;
    expect((r.month, r.monthYear), (1, 2027));
  });

  test('week numbers follow the calendar', () {
    expect(isoWeek(DateTime(2026, 12, 14)), 51);
    expect(isoWeek(DateTime(2026, 12, 28)), 53);
    expect(isoWeek(DateTime(2027, 1, 3)), 53);
    expect(isoWeek(DateTime(2027, 1, 4)), 1);
  });

  group('the shelf', () {
    final list = [
      for (var i = 0; i < 80; i++) pay(DateTime(2026, 10, 5 + i, 9), 100),
    ];

    test('has everything that is over, newest first', () {
      final weeks = RecapShelf.all(list, period: ReportPeriod.week, now: now);
      expect(weeks.first.title, 'Week 51');
      expect(weeks.last.title, 'Week 41');
      expect(weeks.length, 11);
      final months = RecapShelf.all(list, period: ReportPeriod.month, now: now);
      expect([for (final m in months) m.title], ['November', 'October']);
    });

    test('has this year only from the middle of December', () {
      List<Recap> years(DateTime at) =>
          RecapShelf.all(list, period: ReportPeriod.year, now: at);
      expect(years(DateTime(2026, 12, 14)), isEmpty);
      final soFar = years(DateTime(2026, 12, 15)).single;
      expect(soFar.isOver, isFalse);
      expect(soFar.dates, '1 Jan – 15 Dec 2026');
      final whole = years(DateTime(2027, 1, 2)).single;
      expect(whole.isOver, isTrue);
      expect(whole.id, isNot(soFar.id));
    });

    test('offers the longest new one, once', () {
      Recap? fresh(DateTime at, [Set<String> seen = const {}]) =>
          RecapShelf.fresh(list, now: at, seen: seen);
      final monday = DateTime(2026, 12, 7, 8);
      final month = fresh(monday)!;
      expect(month.title, 'November');
      final week = fresh(monday, {month.id})!;
      expect(week.title, 'Week 49');
      expect(fresh(monday, {month.id, week.id}), isNull);
      // A few days on, it's old news.
      expect(fresh(DateTime(2026, 12, 11, 9)), isNull);
    });
  });
}
