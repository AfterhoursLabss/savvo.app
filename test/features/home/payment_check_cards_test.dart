import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/features/home/home_screen.dart';

import '../../helpers.dart';

void main() {
  const gpay = 'com.google.android.apps.nbu.paisa.user';
  // Google Pay open 11:30–11:31 today, nothing logged.
  final start = testNow.subtract(const Duration(minutes: 30));
  final end = start.add(const Duration(minutes: 1));

  Future<TestStores> pumpHome(
    WidgetTester tester, {
    List<Transaction> transactions = const [],
    bool access = true,
  }) async {
    tester.view
      ..physicalSize = const Size(1170, 5000)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final stores = await makeStores(transactions: transactions);
    stores.usageSource
      ..access = access
      ..open(gpay, start, end);
    await stores.usage.refresh();
    await tester.pumpWidget(wrapApp(stores, const HomeScreen()));
    await tester.pumpAndSettle();
    return stores;
  }

  testWidgets('asks about a Google Pay visit and logs the payment', (
    tester,
  ) async {
    final stores = await pumpHome(tester);
    expect(find.text('Did you pay with Google Pay?'), findsOneWidget);
    expect(find.text('11:31 AM'), findsOneWidget);
    expect(find.text('Nothing was logged around then.'), findsOneWidget);

    await tester.tap(find.text('Add payment'));
    await tester.pumpAndSettle();
    expect(find.textContaining('How much, and what for?'), findsOneWidget);
    await tester.enterText(find.byType(CupertinoTextField), '20 rahul');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final added = stores.store.transactions.single;
    expect(added.amountPaise, 2000);
    expect(added.date, end);
    expect(added.app, 'Google Pay');
    expect(added.source, TransactionSource.manual);
    expect(find.text('Did you pay with Google Pay?'), findsNothing);
  });

  testWidgets('the choices sit side by side', (tester) async {
    await pumpHome(tester);
    expect(
      tester.getCenter(find.text('No')).dy,
      tester.getCenter(find.text('Add payment')).dy,
    );
  });

  testWidgets('No hides it, with Undo', (tester) async {
    final stores = await pumpHome(tester);
    await tester.tap(find.text('No'));
    await tester.pumpAndSettle();
    expect(find.text('Did you pay with Google Pay?'), findsNothing);
    expect(stores.settings.dismissedVisits, hasLength(1));

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Did you pay with Google Pay?'), findsOneWidget);
    expect(stores.store.transactions, isEmpty);
  });

  testWidgets('Google Pay opened again after No is asked about again', (
    tester,
  ) async {
    final stores = await pumpHome(tester);
    await tester.tap(find.text('No'));
    await tester.pumpAndSettle();
    expect(find.text('Did you pay with Google Pay?'), findsNothing);

    // Back in Google Pay a minute later, for another minute.
    stores.usageSource.open(
      gpay,
      end.add(const Duration(minutes: 1)),
      end.add(const Duration(minutes: 2)),
    );
    await stores.usage.refresh();
    await tester.pumpAndSettle();
    expect(find.text('Did you pay with Google Pay?'), findsOneWidget);
    expect(find.text('11:33 AM'), findsOneWidget);
  });

  testWidgets('several visits: one at a time, each named and timed', (
    tester,
  ) async {
    final stores = await pumpHome(tester);
    // PhonePe at 9 AM, three hours before the Google Pay visit.
    stores.usageSource.open(
      'com.phonepe.app',
      DateTime(2026, 11, 20, 9),
      DateTime(2026, 11, 20, 9, 1),
    );
    await stores.usage.refresh();
    await tester.pumpAndSettle();
    expect(find.text('Did you pay with Google Pay?'), findsOneWidget);
    expect(find.text('11:31 AM'), findsOneWidget);
    expect(find.text('1 of 2'), findsOneWidget);
    expect(find.text('Did you pay with PhonePe?'), findsNothing);

    // No answers that visit only; the next one takes its place.
    await tester.tap(find.text('No'));
    await tester.pumpAndSettle();
    expect(find.text('Got it, no payment at 11:31 AM'), findsOneWidget);
    expect(find.text('Did you pay with Google Pay?'), findsNothing);
    expect(find.text('Did you pay with PhonePe?'), findsOneWidget);
    expect(find.text('9:01 AM'), findsOneWidget);
    expect(find.text('1 of 2'), findsNothing);

    await tester.tap(find.text('No'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Did you pay with'), findsNothing);

    // Coming back to the app reads the visits again: still answered.
    await stores.usage.refresh();
    await tester.pumpAndSettle();
    expect(find.textContaining('Did you pay with'), findsNothing);
  });

  testWidgets('not asked when a payment was logged then', (tester) async {
    await pumpHome(
      tester,
      transactions: [
        Transaction(
          id: 's',
          amountPaise: 2000,
          payee: 'Rahul',
          category: Category.other,
          date: end.add(const Duration(seconds: 20)),
          source: TransactionSource.sms,
        ),
      ],
    );
    expect(find.text('Did you pay with Google Pay?'), findsNothing);
  });

  testWidgets('not asked without usage access', (tester) async {
    await pumpHome(tester, access: false);
    expect(find.text('Did you pay with Google Pay?'), findsNothing);
  });
}
