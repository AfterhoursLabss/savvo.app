import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/data/month_cycle.dart';
import 'package:savvo/features/home_widget/home_widget_sync.dart';
import 'package:savvo/features/home_widget/widget_snapshot.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

Transaction _paid(int paise, DateTime at, {Direction? direction}) =>
    Transaction(
      id: '$at-$paise',
      amountPaise: paise,
      payee: 'Fake Shop',
      category: Category.food,
      date: at,
      direction: direction ?? Direction.debit,
      source: TransactionSource.manual,
    );

void main() {
  final november = [
    _paid(105000, DateTime(2026, 11, 20, 9)),
    _paid(4550, DateTime(2026, 11, 20, 10)),
    _paid(200000, DateTime(2026, 11, 3)),
    _paid(30000, DateTime(2026, 10, 29)),
    // Money in is never part of it.
    _paid(9900000, DateTime(2026, 11, 2), direction: Direction.credit),
  ];

  Future<Map<String, dynamic>> snapshot({
    MonthCycle cycle = const MonthCycle(),
  }) async {
    final s = await makeStores(transactions: november);
    return jsonDecode(widgetSnapshot(s.store, cycle)) as Map<String, dynamic>;
  }

  test('has this month and the next, with six days before them', () async {
    final s = await snapshot();
    expect(s['first'], '2026-10-26');
    const length = 6 + 30 + 31;
    for (final list in ['heights', 'payments', 'amounts']) {
      expect(s[list], hasLength(length), reason: list);
    }
    expect(s['months'], [
      {'title': 'Spent in November', 'start': 6, 'days': 30, 'total': '₹3,096'},
      {'title': 'Spent in December', 'start': 36, 'days': 31, 'total': '₹0'},
    ]);
  });

  test('each day has its total, payments and height', () async {
    final s = await snapshot();
    const today = 6 + 19;
    expect(s['amounts'][today], '₹1,096');
    expect(s['payments'][today], 2);
    // 29 October, before the month.
    expect(s['amounts'][3], '₹300');
    // Taller for more, nothing for a day without spending.
    final heights = (s['heights'] as List).cast<num>();
    expect(heights[8], greaterThan(heights[today]));
    expect(heights[today], greaterThan(heights[3]));
    expect(heights[7], 0);
  });

  test('follows the salary day', () async {
    final s = await snapshot(cycle: const MonthCycle(25));
    expect(s['first'], '2026-10-19');
    expect(s['months'][0], {
      'title': 'Spent 25 Oct – 24 Nov',
      'start': 6,
      'days': 31,
      'total': '₹3,396',
    });
    expect(s['months'][1]['title'], 'Spent 25 Nov – 24 Dec');
  });

  testWidgets('is saved again when a payment is added', (tester) async {
    final s = await makeStores();
    final sync = HomeWidgetSync(store: s.store, settings: s.settings)..start();
    addTearDown(sync.dispose);
    await tester.pump();
    final prefs = await SharedPreferences.getInstance();
    String total() {
      final json = jsonDecode(prefs.getString('widget_snapshot')!);
      return (json as Map)['months'][0]['total'] as String;
    }

    expect(total(), '₹0');
    var told = 0;
    s.settings.addListener(() => told++);

    await s.store.addAll([_paid(42000, testNow)]);
    await tester.pump(const Duration(milliseconds: 100));
    expect(total(), '₹0');
    await tester.pump(const Duration(milliseconds: 300));
    expect(total(), '₹420');
    // Saving it isn't a change of settings, or it would never end.
    expect(told, 0);

    // Leaving Savvo doesn't lose a save that was still waiting.
    await s.store.addAll([_paid(8000, testNow)]);
    sync.didChangeAppLifecycleState(AppLifecycleState.paused);
    await tester.pump();
    expect(total(), '₹500');
  });
}
