import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/features/home/home_screen.dart';
import 'package:savvo/features/home/widgets/month_summary_card.dart';

import '../helpers.dart';

void main() {
  testWidgets('shows month total, budget status and review chip', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1170, 5000)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final stores = await makeStores(
      transactions: [
        Transaction(
          id: 'a',
          amountPaise: 25000,
          payee: 'Swiggy',
          category: Category.food,
          date: testNow,
        ),
        Transaction(
          id: 'b',
          amountPaise: 149900,
          payee: 'AMZN Mktp',
          category: Category.other,
          date: testNow,
          needsReview: true,
        ),
      ],
      prefs: {'monthly_budget_paise': 1000000},
    );

    await tester.pumpWidget(wrapApp(stores, const HomeScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Good afternoon'), findsOneWidget);
    expect(find.text('Home'), findsNothing);
    expect(find.text('Spent in November'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(MonthSummaryCard),
        matching: find.text('₹1,749'),
      ),
      findsOneWidget,
    );
    expect(find.text('₹8,251 left of ₹10,000'), findsOneWidget);
    expect(find.text('1 needs review'), findsOneWidget);
    expect(find.text('Swiggy'), findsOneWidget);
  });

  testWidgets('review chip opens the review flow and fixes a category', (
    tester,
  ) async {
    final stores = await makeStores(
      transactions: [
        Transaction(
          id: 'b',
          amountPaise: 149900,
          payee: 'AMZN Mktp',
          category: Category.other,
          date: testNow,
          needsReview: true,
        ),
      ],
    );
    await tester.pumpWidget(wrapApp(stores, const HomeScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('1 needs review'));
    await tester.pumpAndSettle();
    expect(find.text('What was this?'), findsOneWidget);

    await tester.tap(find.text('Shopping'));
    await tester.pump(const Duration(milliseconds: 300)); // selection beat
    await tester.pumpAndSettle();
    expect(stores.store.byId('b')!.category, Category.shopping);
    expect(find.text('All caught up'), findsOneWidget);
  });

  testWidgets('tapping the highlighted guess confirms it in one tap', (
    tester,
  ) async {
    final stores = await makeStores(
      transactions: [
        Transaction(
          id: 'b',
          amountPaise: 149900,
          payee: 'AMZN Mktp',
          category: Category.shopping,
          date: testNow,
          needsReview: true,
        ),
      ],
    );
    await tester.pumpWidget(wrapApp(stores, const HomeScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 needs review'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Looks right'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Shopping, suggested'));
    await tester.pump(const Duration(milliseconds: 300)); // selection beat
    await tester.pumpAndSettle();
    expect(stores.store.byId('b')!.needsReview, isFalse);
    expect(stores.store.byId('b')!.category, Category.shopping);
    expect(find.text('All caught up'), findsOneWidget);
  });

  testWidgets('shows money in and out, and what is left of the income', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1170, 4000)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final stores = await makeStores(
      transactions: [
        Transaction(
          id: 'a',
          amountPaise: 3200000,
          payee: 'Rent',
          category: Category.bills,
          date: testNow,
        ),
        Transaction(
          id: 'b',
          amountPaise: 50000,
          payee: 'Refund',
          category: Category.income,
          date: testNow,
          direction: Direction.credit,
        ),
        Transaction(
          id: 'c',
          amountPaise: 900000,
          payee: 'Own account',
          category: Category.transfer,
          date: testNow,
          excluded: true,
        ),
      ],
      prefs: {'monthly_income_paise': 3000000},
    );

    await tester.pumpWidget(wrapApp(stores, const HomeScreen()));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(MonthSummaryCard),
        matching: find.text('+₹500'),
      ),
      findsOneWidget,
    );
    expect(find.text('−₹32,000'), findsOneWidget);
    expect(find.text('Over your income'), findsOneWidget);
    expect(find.text('-₹2,000'), findsOneWidget);
    expect(find.text('You spent ₹2,000 more than your income'), findsOneWidget);
    expect(find.text('Savvo noticed'), findsOneWidget);
    expect(find.text('Spending is ahead of your income'), findsOneWidget);
  });

  testWidgets('without an income Home offers to add one', (tester) async {
    final stores = await makeStores();
    await tester.pumpWidget(wrapApp(stores, const HomeScreen()));
    await tester.pumpAndSettle();

    // The income card (the getting-started quest below says the same).
    await tester.tap(find.bySemanticsLabel('Add your monthly income').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(CupertinoTextField), '30000');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(stores.settings.monthlyIncomePaise, 3000000);
    expect(find.text('Left from your income'), findsOneWidget);
  });

  testWidgets('with a salary day, Home counts from that day', (tester) async {
    final stores = await makeStores(
      transactions: [
        // Before the cycle started: not counted.
        Transaction(
          id: 'old',
          amountPaise: 900000,
          payee: 'Rent',
          category: Category.home,
          date: DateTime(2026, 10, 24),
        ),
        Transaction(
          id: 'new',
          amountPaise: 50000,
          payee: 'Swiggy',
          category: Category.food,
          date: DateTime(2026, 10, 26),
        ),
      ],
      prefs: {'month_start_day': 25},
    );
    await tester.pumpWidget(wrapApp(stores, const HomeScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Spent since 25 Oct'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(MonthSummaryCard),
        matching: find.text('₹500'),
      ),
      findsOneWidget,
    );
  });
}
