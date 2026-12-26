import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/app.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/features/activity/activity_screen.dart';
import 'package:savvo/features/activity/transaction_detail_screen.dart';
import 'package:savvo/features/quick_add/quick_add_sheet.dart';
import 'package:savvo/features/recap/recaps_screen.dart';
import 'package:savvo/features/reminders/reminder_taps.dart';
import 'package:savvo/features/review/review_sheet.dart';
import 'package:savvo/features/share/share_screen.dart';

import '../helpers.dart';

Transaction _pay({bool needsReview = false}) => Transaction(
  id: 'sms-a',
  amountPaise: 42000,
  payee: 'Swiggy',
  category: needsReview ? Category.other : Category.food,
  date: testNow,
  source: TransactionSource.sms,
  needsReview: needsReview,
);

void main() {
  setUp(ReminderTaps.reset);

  Future<TestStores> pump(
    WidgetTester tester, {
    List<Transaction> transactions = const [],
  }) async {
    tester.view
      ..physicalSize = const Size(2400, 5200)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = await makeStores(transactions: transactions);
    await tester.pumpWidget(
      SavvoApp(
        store: s.store,
        settings: s.settings,
        sms: s.sms,
        notifications: s.notifications,
        usage: s.usage,
        reminders: s.reminders,
        categories: s.categories,
        showIntro: false,
      ),
    );
    await tester.pumpAndSettle();
    return s;
  }

  testWidgets('one payment opens it, with the list behind', (tester) async {
    // The tap that opens Savvo comes before the shell exists.
    ReminderTaps.deliver('payment:sms-a');
    await pump(tester, transactions: [_pay()]);
    expect(find.byType(TransactionDetailScreen), findsOneWidget);
    await tester.tap(find.byType(CupertinoNavigationBarBackButton));
    await tester.pumpAndSettle();
    expect(find.byType(ActivityScreen), findsOneWidget);
  });

  testWidgets('several payments, or one since deleted, open the list', (
    tester,
  ) async {
    await pump(tester, transactions: [_pay()]);
    for (final payload in ['list', 'payment:gone']) {
      ReminderTaps.deliver(payload);
      await tester.pumpAndSettle();
      expect(find.byType(ActivityScreen), findsOneWidget, reason: payload);
      expect(find.byType(TransactionDetailScreen), findsNothing);
    }
  });

  testWidgets('a recap opens it, with Insights behind', (tester) async {
    final s = await pump(
      tester,
      transactions: [
        for (var i = 0; i < 5; i++)
          Transaction(
            id: '$i',
            amountPaise: 42000,
            payee: 'Swiggy',
            category: Category.food,
            date: DateTime(2026, 11, 9 + i, 9),
          ),
      ],
    );
    ReminderTaps.deliver('recap:week:2026-11-09');
    await tester.pumpAndSettle();
    expect(find.byType(ShareScreen), findsOneWidget);
    expect(find.text('Week 46'), findsWidgets);
    expect(s.settings.seenRecaps, {'week-2026-11-9'});

    // Its payments were deleted since: the recaps there are.
    ReminderTaps.deliver('recap:week:2026-10-05');
    await tester.pumpAndSettle();
    expect(find.byType(RecapsScreen), findsOneWidget);
  });

  testWidgets('the evening reminder opens Quick add', (tester) async {
    await pump(tester, transactions: [_pay()]);
    ReminderTaps.deliver('small');
    await tester.pumpAndSettle();
    expect(find.byType(QuickAddSheet), findsOneWidget);
  });

  testWidgets('or the review, when payments are waiting', (tester) async {
    await pump(tester, transactions: [_pay(needsReview: true)]);
    ReminderTaps.deliver('small');
    await tester.pumpAndSettle();
    expect(find.byType(ReviewSheet), findsOneWidget);
  });
}
