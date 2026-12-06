import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/features/activity/activity_screen.dart';
import 'package:savvo/features/insights/insights_screen.dart';

import '../helpers.dart';

void main() {
  final txns = [
    Transaction(
      id: 'nov',
      amountPaise: 25000,
      payee: 'Swiggy',
      category: Category.food,
      date: DateTime(2026, 11, 18),
    ),
    Transaction(
      id: 'oct',
      amountPaise: 120000,
      payee: 'Zerodha',
      category: Category.investment,
      date: DateTime(2026, 10, 5),
    ),
  ];

  testWidgets('Activity month chips show earlier months', (tester) async {
    final stores = await makeStores(transactions: txns);
    await tester.pumpWidget(wrapApp(stores, const ActivityScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Oct'), findsOneWidget);
    await tester.tap(find.text('Oct'));
    await tester.pumpAndSettle();
    expect(find.text('Zerodha'), findsOneWidget);
    expect(find.text('Swiggy'), findsNothing);
    expect(find.text('1 payment · ₹1,200 out · ₹0 in'), findsOneWidget);

    await tester.tap(find.text('All time'));
    await tester.pumpAndSettle();
    expect(find.text('Swiggy'), findsOneWidget);
  });

  testWidgets('Insights can step back to last month and return', (
    tester,
  ) async {
    final stores = await makeStores(transactions: txns);
    await tester.pumpWidget(wrapApp(stores, const InsightsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('This month'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Previous'));
    await tester.pumpAndSettle();
    expect(find.text('Last month'), findsOneWidget);
    expect(find.text('Spent last month'), findsOneWidget);
    expect(find.text('Investment'), findsOneWidget);

    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(find.text('This month'), findsOneWidget);
    expect(find.text('Food'), findsOneWidget);
  });
}
