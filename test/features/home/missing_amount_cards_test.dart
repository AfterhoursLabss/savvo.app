import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/features/home/home_screen.dart';

import '../../helpers.dart';

/// Made-up account and balances.
void main() {
  Transaction sms(String id, int rupees, DateTime at, int balance) =>
      Transaction(
        id: id,
        amountPaise: rupees * 100,
        payee: 'Payee $id',
        category: Category.groceries,
        date: at,
        source: TransactionSource.sms,
        bank: 'HDFC Bank',
        account: '1234',
        balancePaise: balance * 100,
      );

  // Yesterday 10 AM: ₹10,000 left. Today 11 AM: ₹300 paid, ₹9,580 left, so
  // ₹120 went somewhere Savvo didn't see.
  final yesterday = testNow.subtract(const Duration(hours: 26));
  final today = testNow.subtract(const Duration(hours: 1));

  Future<TestStores> pumpHome(
    WidgetTester tester, {
    Map<String, Object> prefs = const {},
  }) async {
    tester.view
      ..physicalSize = const Size(1170, 5000)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final stores = await makeStores(
      transactions: [
        sms('a', 500, yesterday, 10000),
        sms('b', 300, today, 9580),
      ],
      prefs: prefs,
    );
    await tester.pumpWidget(wrapApp(stores, const HomeScreen()));
    await tester.pumpAndSettle();
    return stores;
  }

  testWidgets('shows the missing amount and adds it as an expense', (
    tester,
  ) async {
    final stores = await pumpHome(tester);
    expect(find.text('A ₹120 payment we missed?'), findsOneWidget);
    expect(
      find.text(
        'Your HDFC Bank XX1234 balance fell ₹120 more than the payments '
        'Savvo logged since yesterday. Often a small UPI payment your bank '
        "didn't text about.",
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Add as expense'));
    await tester.pumpAndSettle();
    // Quick add opens with the amount filled in; the user names it.
    expect(find.textContaining('What was it?'), findsOneWidget);
    await tester.enterText(find.byType(CupertinoTextField), '120 chai');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final added = stores.store.transactions.firstWhere(
      (t) => t.source == TransactionSource.manual,
    );
    expect(added.amountPaise, 12000);
    expect(added.account, '1234');
    expect(added.date, today);
    expect(find.text('A ₹120 payment we missed?'), findsNothing);
  });

  testWidgets('"It was cash" logs a cash withdrawal', (tester) async {
    final stores = await pumpHome(tester);
    await tester.tap(find.text('It was cash'));
    await tester.pumpAndSettle();
    final cash = stores.store.transactions.firstWhere(
      (t) => t.source == TransactionSource.manual,
    );
    expect(cash.category, Category.cash);
    expect(cash.amountPaise, 12000);
    expect(find.text('A ₹120 payment we missed?'), findsNothing);
  });

  testWidgets('Ignore hides it, adding nothing, with Undo', (tester) async {
    final stores = await pumpHome(tester);
    await tester.tap(find.text('Ignore'));
    await tester.pumpAndSettle();
    expect(find.text('A ₹120 payment we missed?'), findsNothing);
    expect(stores.store.transactions, hasLength(2));
    expect(stores.settings.dismissedGaps, hasLength(1));

    // Undo brings it back.
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('A ₹120 payment we missed?'), findsOneWidget);
    expect(stores.settings.dismissedGaps, isEmpty);
  });

  testWidgets('a gap from before Savvo was set up is never asked about', (
    tester,
  ) async {
    // Bank SMS turned on today at 9 AM: the ₹120 gap started yesterday, in
    // messages the first import read, so it isn't shown.
    await pumpHome(
      tester,
      prefs: {
        'balance_watch_since_ms': testNow
            .subtract(const Duration(hours: 3))
            .millisecondsSinceEpoch,
      },
    );
    expect(find.text('Add as expense'), findsNothing);
  });
}
