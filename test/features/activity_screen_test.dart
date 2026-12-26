import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/data/transaction_store.dart';
import 'package:savvo/features/activity/activity_screen.dart';

import '../helpers.dart';

void main() {
  final now = testNow;

  Future<TransactionStore> pump(WidgetTester tester) async {
    final stores = await makeStores(
      transactions: [
        Transaction(
          id: 'a',
          amountPaise: 25000,
          payee: 'Swiggy',
          category: Category.food,
          date: now,
        ),
        Transaction(
          id: 'b',
          amountPaise: 18900,
          payee: 'Uber',
          category: Category.travel,
          date: now.subtract(const Duration(days: 1)),
        ),
      ],
    );
    await tester.pumpWidget(wrapApp(stores, const ActivityScreen()));
    return stores.store;
  }

  testWidgets('groups by day with day totals', (tester) async {
    await pump(tester);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('Swiggy'), findsOneWidget);
    expect(find.text('Uber'), findsOneWidget);
  });

  testWidgets('search narrows the list', (tester) async {
    await pump(tester);
    await tester.enterText(find.byType(CupertinoSearchTextField), 'ub');
    await tester.pump();
    expect(find.text('Swiggy'), findsNothing);
    expect(find.text('Uber'), findsOneWidget);
  });

  testWidgets('swipe right deletes, Undo brings it back', (tester) async {
    final store = await pump(tester);
    await tester.drag(find.text('Swiggy'), const Offset(500, 0));
    await tester.pumpAndSettle();
    expect(store.byId('a'), isNull);
    expect(find.text('Deleted ₹250 · Swiggy'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(store.byId('a'), isNotNull);
    expect(find.text('Swiggy'), findsOneWidget);
  });

  testWidgets('filter pills narrow by category', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Travel').first);
    await tester.pumpAndSettle();
    expect(find.text('Swiggy'), findsNothing);
    expect(find.text('Uber'), findsOneWidget);
  });

  testWidgets('tapping a row opens the detail screen', (tester) async {
    final store = await pump(tester);
    await tester.tap(find.text('Uber'));
    await tester.pumpAndSettle();
    expect(find.text('Payment'), findsOneWidget);
    expect(find.bySemanticsLabel('₹189'), findsOneWidget);
    expect(find.text('Travel'), findsOneWidget);
    expect(store.byId('b'), isNotNull);
  });

  testWidgets('Money in / Money out narrows the list and sums both', (
    tester,
  ) async {
    final store = await pump(tester);
    await store.addManual(
      amountPaise: 300000,
      payee: 'Salary',
      category: Category.income,
      direction: Direction.credit,
      date: now,
    );
    await tester.pumpAndSettle();
    expect(find.text('+₹3,000'), findsWidgets); // row and day header

    await tester.tap(find.text('Money in'));
    await tester.pumpAndSettle();
    expect(find.text('Salary'), findsOneWidget);
    expect(find.text('Swiggy'), findsNothing);
    expect(find.text('1 payment · ₹3,000 in'), findsOneWidget);

    await tester.tap(find.text('Money out'));
    await tester.pumpAndSettle();
    expect(find.text('Salary'), findsNothing);
    expect(find.text('2 payments · ₹439 out'), findsOneWidget);
  });

  testWidgets('direction comes from the data: arrows, no manual switch', (
    tester,
  ) async {
    final store = await pump(tester);
    await store.addManual(
      amountPaise: 300000,
      payee: 'Salary',
      category: Category.income,
      direction: Direction.credit,
      date: now,
    );
    await tester.pumpAndSettle();
    // One arrow each in the filter control, and one on the payment in: money
    // out is the plain amount.
    expect(find.byIcon(CupertinoIcons.arrow_up_right), findsOneWidget);
    expect(find.byIcon(CupertinoIcons.arrow_down_left), findsNWidgets(2));

    await tester.tap(find.text('Swiggy'));
    await tester.pumpAndSettle();
    expect(find.text('Paid to Swiggy'), findsOneWidget);
    expect(find.text('Received'), findsNothing);
    expect(find.byType(CupertinoSwitch), findsNothing);
  });
}
