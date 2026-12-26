import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/data/month_cycle.dart';
import 'package:savvo/features/home/nudge_picture.dart';
import 'package:savvo/features/home/noticed_card.dart';
import 'package:savvo/features/home/nudges.dart';

import '../../support/recording_pen.dart';

void main() {
  final now = DateTime(2026, 11, 20, 18);
  var n = 0;

  Transaction pay(
    int rupees,
    DateTime date, {
    String payee = 'Shop',
    Category category = Category.shopping,
    bool excluded = false,
  }) => Transaction(
    id: 't${n++}',
    amountPaise: rupees * 100,
    payee: payee,
    category: category,
    date: date,
    excluded: excluded,
  );

  List<Nudge> run(
    List<Transaction> all, {
    int budget = 3000000,
    int income = 0,
  }) => NudgeEngine.build(
    transactions: all,
    now: now,
    budgetPaise: budget,
    incomePaise: income,
  );

  Iterable<String> ids(List<Nudge> list) => list.map((x) => x.id);

  test('nothing to say without payments this month', () {
    expect(run([pay(500, DateTime(2026, 10, 3))]), isEmpty);
  });

  test('over budget comes first and names the biggest want', () {
    final list = run([
      pay(25000, DateTime(2026, 11, 2), category: Category.shopping),
      pay(8000, DateTime(2026, 11, 3), category: Category.food),
    ]);
    expect(list.first.id, 'budget-over');
    expect(list.first.title, "You're ₹3,000 past your budget");
    expect(list.first.body, contains('Shopping'));
  });

  test('projects the month and gives a daily amount', () {
    final list = run([pay(24000, DateTime(2026, 11, 10))]);
    final pace = list.firstWhere((x) => x.id == 'budget-pace');
    expect(pace.title, 'On pace for ₹36,000 this month');
    expect(pace.body, contains('₹545 a day for the next 11 days'));
  });

  test('income: spending ahead of it, or how much is kept', () {
    final over = run([pay(32000, DateTime(2026, 11, 5))], income: 3000000);
    expect(ids(over), contains('income-over'));

    final kept = run([pay(6000, DateTime(2026, 11, 5))], income: 3000000);
    final win = kept.firstWhere((x) => x.id == 'income-saved');
    expect(win.title, '80% of your income is still yours');
  });

  test('category up and down vs the same point last month', () {
    final list = run([
      pay(3000, DateTime(2026, 11, 4), category: Category.shopping),
      pay(1000, DateTime(2026, 10, 4), category: Category.shopping),
      pay(500, DateTime(2026, 11, 6), category: Category.travel),
      pay(2500, DateTime(2026, 10, 6), category: Category.travel),
      // after 20 Oct: not part of the comparison
      pay(9000, DateTime(2026, 10, 28), category: Category.shopping),
    ]);
    final up = list.firstWhere((x) => x.id == 'cat-up-shopping');
    expect(up.title, 'Shopping is up 200% vs October');
    expect(up.body, startsWith('₹2,000 more than by this time in October'));
    expect(ids(list), contains('cat-down-travel'));
  });

  test('delivery apps, late nights and small spends', () {
    final list = run([
      for (var d = 1; d <= 4; d++)
        pay(
          300,
          DateTime(2026, 11, d, 23),
          payee: d.isEven ? 'Swiggy' : 'Zomato Ltd',
          category: Category.food,
        ),
      for (var d = 1; d <= 15; d++) pay(40, DateTime(2026, 11, d, 9)),
    ]);
    final delivery = list.firstWhere((x) => x.id == 'delivery');
    expect(delivery.title, 'Swiggy & Zomato know you by name');
    expect(delivery.body, contains('4 orders this month, ₹1,200'));
    expect(ids(list), containsAll(['late', 'small']));
  });

  test('repeat payments of the same amount look like subscriptions', () {
    final list = run([
      for (final m in [9, 10, 11]) ...[
        pay(
          649,
          DateTime(2026, m, 5),
          payee: 'Netflix',
          category: Category.entertainment,
        ),
        pay(
          119,
          DateTime(2026, m, 8),
          payee: 'Spotify',
          category: Category.entertainment,
        ),
      ],
    ]);
    final subs = list.firstWhere((x) => x.id == 'subs');
    expect(subs.title, '2 repeat payments ≈ ₹768 a month');
  });

  test('excluded payments never count', () {
    final list = run([
      pay(50000, DateTime(2026, 11, 2), excluded: true),
      pay(100, DateTime(2026, 11, 2)),
    ]);
    expect(ids(list), isNot(contains('budget-over')));
  });

  test('never more than the maximum, best first', () {
    final list = run([
      for (var d = 1; d <= 20; d++) ...[
        pay(
          400,
          DateTime(2026, 11, d, 23),
          payee: 'Swiggy',
          category: Category.food,
        ),
        pay(50, DateTime(2026, 11, d, 8)),
        pay(
          300,
          DateTime(2026, 11, d, 12),
          payee: 'Blinkit',
          category: Category.groceries,
        ),
      ],
      pay(5000, DateTime(2026, 11, 3), category: Category.cash),
      pay(236, DateTime(2026, 11, 3), category: Category.charges),
    ], income: 1000000);
    expect(list.length, NudgeEngine.maxNudges);
    for (var i = 1; i < list.length; i++) {
      expect(list[i - 1].priority, greaterThanOrEqualTo(list[i].priority));
    }
  });

  test('a salary-day cycle compares with the same point last cycle', () {
    final list = NudgeEngine.build(
      transactions: [
        pay(3000, DateTime(2026, 11, 2), category: Category.shopping),
        pay(1000, DateTime(2026, 10, 2), category: Category.shopping),
        // Before last cycle's same point (25 Sep + 26 days): not compared.
        pay(9000, DateTime(2026, 10, 23), category: Category.shopping),
      ],
      now: now,
      budgetPaise: 3000000,
      incomePaise: 0,
      cycle: const MonthCycle(25),
    );
    final up = list.firstWhere((x) => x.id == 'cat-up-shopping');
    expect(up.title, 'Shopping is up 200% vs last cycle');
  });

  group('pictures use the same figures as the words', () {
    T pictureOf<T extends NudgePicture>(List<Nudge> list, String id) =>
        list.firstWhere((x) => x.id == id).picture as T;

    test('a category then and now', () {
      final list = run([
        pay(3000, DateTime(2026, 11, 4)),
        pay(1000, DateTime(2026, 10, 4)),
      ]);
      final p = pictureOf<ShopsPicture>(list, 'cat-up-shopping');
      expect((p.before, p.after), (100000, 300000));
      expect(p.beforeLabel, 'By 20 Oct ₹1,000');
      expect(p.afterLabel, 'Now ₹3,000');
    });

    test('budget: past it, heading past it, and what is left', () {
      final over = pictureOf<LimitPicture>(
        run([pay(33000, DateTime(2026, 11, 2))]),
        'budget-over',
      );
      expect(
        (over.value, over.limit, over.projected),
        (3300000, 3000000, null),
      );
      final pace = pictureOf<LimitPicture>(
        run([pay(24000, DateTime(2026, 11, 10))]),
        'budget-pace',
      );
      expect(pace.projected, 3600000);
      final ok = pictureOf<TankPicture>(
        run([pay(6000, DateTime(2026, 11, 10))]),
        'budget-ok',
      );
      expect(ok.share, closeTo(0.8, 0.001));
      expect(ok.label, '80% left');
    });

    test('weekends by weekday, and a day without spending', () {
      final list = run([
        pay(2000, DateTime(2026, 11, 14)), // Saturday
        pay(3000, DateTime(2026, 11, 15)), // Sunday
        pay(500, DateTime(2026, 11, 18)), // Wednesday
      ]);
      final week = pictureOf<TowersPicture>(list, 'weekend');
      expect(week.values, [0, 0, 50000, 0, 0, 200000, 300000]);
      final quiet = pictureOf<TowersPicture>(list, 'no-spend');
      expect(quiet.values, [200000, 300000, 0, 0, 50000, 0, 0]);
      expect(quiet.labels.join(), 'SSMTWTF');
    });

    test('one thing per payment, and the biggest in the middle', () {
      final list = run([
        for (var d = 1; d <= 16; d++) pay(40 + d, DateTime(2026, 11, d, 9)),
      ]);
      final small = pictureOf<CountPicture>(list, 'small');
      expect((small.count, small.label), (16, '16 small payments'));
      final row = pictureOf<TowersPicture>(list, 'biggest');
      expect(row.values, [5300, 5500, 5600, 5400, 5200]);
      expect(row.labels[2], '₹56');
    });
  });

  test('what goes on a shared card has no amount and no payee', () {
    final busy = [
      for (var d = 1; d <= 19; d++) ...[
        pay(
          45,
          DateTime(2026, 11, d, 9),
          payee: 'Ramu Tea',
          category: Category.food,
        ),
        pay(
          310,
          DateTime(2026, 11, d, 23),
          payee: 'Zomato',
          category: Category.food,
        ),
        if (d.isEven)
          pay(
            420,
            DateTime(2026, 11, d, 12),
            payee: 'Blinkit',
            category: Category.groceries,
          ),
      ],
      pay(
        4000,
        DateTime(2026, 11, 5),
        payee: 'HDFC ATM',
        category: Category.cash,
      ),
      pay(
        590,
        DateTime(2026, 11, 6),
        payee: 'HDFC',
        category: Category.charges,
      ),
      pay(
        2500,
        DateTime(2026, 11, 7),
        payee: 'Groww',
        category: Category.investment,
      ),
      pay(6000, DateTime(2026, 10, 4), payee: 'Myntra'),
      for (final m in [9, 10, 11])
        for (final who in ['Netflix', 'Spotify', 'Jio'])
          pay(299, DateTime(2026, m, 8), payee: who, category: Category.bills),
      for (final d in [14, 15])
        pay(3000, DateTime(2026, 11, d), payee: 'Westside'),
    ];
    const payees = [
      'Ramu', 'Zomato', 'Blinkit', 'HDFC', 'Groww', 'Myntra', 'Netflix',
      'Spotify', 'Jio', 'Westside', //
    ];
    final seen = <String>{};
    for (final (budget, income) in [
      (100000, 100000), (2000000, 2100000), (3000000, 3000000),
      (9000000, 9000000), (0, 0), //
    ]) {
      for (final part in [
        busy,
        busy.skip(30).toList(),
        busy.reversed.take(12).toList(),
      ]) {
        for (final x in run(part, budget: budget, income: income)) {
          seen.add(x.id);
          final words = RecordingPen.read(NoticedCard(x, month: now)).join(' ');
          expect(words, contains(x.share));
          final labels = switch (x.picture.forSharing()) {
            ShopsPicture(:final beforeLabel, :final afterLabel) =>
              '$beforeLabel $afterLabel',
            LimitPicture(:final limitLabel, :final valueLabel) =>
              '$limitLabel $valueLabel',
            TowersPicture(:final labels) => labels.join(),
            HoardingsPicture(:final names) => names.join(),
            TankPicture(:final label) => label,
            WindowsPicture(:final label) => label,
            CountPicture(:final label) => label,
          };
          expect('$words $labels', isNot(contains('₹')), reason: x.id);
          for (final who in payees) {
            // "Swiggy knows me by name" is the one that says who, on purpose.
            if (x.id == 'delivery') continue;
            expect('$words $labels', isNot(contains(who)), reason: x.id);
          }
        }
      }
    }
    expect(seen.length, greaterThan(12), reason: 'most rules were covered');
  });

  test('on the 31st, last month never runs on into this one', () {
    final list = NudgeEngine.build(
      transactions: [
        pay(4000, DateTime(2026, 12, 1, 9)),
        pay(1000, DateTime(2026, 11, 3)),
      ],
      now: DateTime(2026, 12, 31, 18),
      budgetPaise: 0,
      incomePaise: 0,
    );
    final up = list.firstWhere((x) => x.id == 'cat-up-shopping');
    expect(up.body, startsWith('₹3,000 more'));
    expect((up.picture as ShopsPicture).beforeLabel, 'By 30 Nov ₹1,000');
  });
}
