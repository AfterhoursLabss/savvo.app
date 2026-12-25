import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/app.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/features/quick_add/quick_add_sheet.dart';

import '../../helpers.dart';

void main() {
  Future<TestStores> pumpApp(WidgetTester tester) async {
    final stores = await makeStores();
    await tester.pumpWidget(
      SavvoApp(
        store: stores.store,
        settings: stores.settings,
        sms: stores.sms,
        notifications: stores.notifications,
        usage: stores.usage,
        reminders: stores.reminders,
        categories: stores.categories,
        showIntro: false,
      ),
    );
    await tester.pumpAndSettle();
    return stores;
  }

  Future<void> openQuickAdd(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('Quick add'));
    await tester.pumpAndSettle();
  }

  testWidgets('centre + opens Quick add; saving adds a payment with Undo', (
    tester,
  ) async {
    final store = (await pumpApp(tester)).store;
    await openQuickAdd(tester);

    await tester.enterText(find.byType(CupertinoTextField), '200 petrol');
    await tester.pump();
    expect(find.text('Petrol'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final saved = store.transactions.single;
    expect(saved.amountPaise, 20000);
    expect(saved.category, Category.fuel);
    expect(find.text('Added ₹200 · Petrol'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(store.transactions, isEmpty);
  });

  testWidgets('Quick add works from another tab', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('Insights'));
    await tester.pumpAndSettle();
    await openQuickAdd(tester);
    expect(find.text('Quick add'), findsWidgets);
  });

  testWidgets('suggestion chip fills the field', (tester) async {
    await pumpApp(tester);
    await openQuickAdd(tester);

    await tester.tap(find.text('20 chai'));
    await tester.pumpAndSettle();
    expect(find.text('Chai'), findsOneWidget);
    expect(find.text('Food · today'), findsOneWidget);
  });

  testWidgets('a payment can be dated yesterday or received', (tester) async {
    final store = (await pumpApp(tester)).store;
    await openQuickAdd(tester);

    await tester.enterText(find.byType(CupertinoTextField), '30000 salary');
    await tester.tap(find.text('Received'));
    await tester.tap(find.bySemanticsLabel('Yesterday'));
    await tester.pumpAndSettle();
    expect(find.textContaining('· yesterday'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final saved = store.transactions.single;
    expect(saved.direction, Direction.credit);
    expect(saved.category, Category.income);
    expect(
      DateTime(saved.date.year, saved.date.month, saved.date.day),
      DateTime(testNow.year, testNow.month, testNow.day - 1),
    );
  });

  testWidgets('opened with a category (home screen widget), only the amount '
      'is left to type', (tester) async {
    final stores = await makeStores();
    await tester.pumpWidget(
      wrapApp(
        stores,
        Builder(
          builder: (context) => CupertinoButton(
            onPressed: () =>
                showQuickAddSheet(context, category: Category.travel),
            child: const Text('widget'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('widget'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(CupertinoTextField), '60');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final saved = stores.store.transactions.single;
    expect(saved.amountPaise, 6000);
    expect(saved.category, Category.travel);
  });
}
