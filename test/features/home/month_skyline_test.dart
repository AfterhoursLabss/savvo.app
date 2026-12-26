import 'package:flutter/cupertino.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/transaction_store.dart';
import 'package:savvo/features/home/widgets/month_skyline.dart';

import '../../helpers.dart';

void main() {
  // testNow is Friday 20 November 2026.
  DaySpend day(int d, int paise, int payments) =>
      DaySpend(DateTime(2026, 11, d), paise, payments: payments);

  test('says what a day came to', () {
    String say(DaySpend d) => skylineSentence(d, testNow);
    expect(say(day(20, 105000, 3)), '₹1,050 today, in 3 payments');
    expect(say(day(19, 5000, 1)), '₹50 yesterday, in one payment');
    expect(say(day(14, 0, 0)), 'Nothing spent on Sat, 14 Nov');
    expect(say(day(20, 0, 0)), 'Nothing spent today');
  });

  testWidgets('tap or drag to look at a day, never one still to come', (
    tester,
  ) async {
    final stores = await makeStores();
    final days = [
      for (var d = 1; d <= 30; d++)
        d <= 20 ? day(d, d * 1000, 1) : day(d, 0, 0),
    ];
    await tester.pumpWidget(
      wrapApp(
        stores,
        CupertinoPageScaffold(
          child: MonthSkyline(
            title: 'November',
            spentPaise: 2100000,
            days: days,
            now: testNow,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('₹200 today, in one payment'), findsOneWidget);

    final band = tester.getRect(find.bySemanticsLabel('Spending by day'));
    Offset at(int d) =>
        Offset(band.left + band.width * (d - 0.5) / 30, band.bottom - 10);

    await tester.tapAt(at(3));
    await tester.pumpAndSettle();
    expect(find.text('₹30 on Tue, 3 Nov, in one payment'), findsOneWidget);

    final drag = await tester.startGesture(at(5));
    await drag.moveTo(at(7));
    await drag.moveTo(at(12));
    await tester.pumpAndSettle();
    expect(find.text('₹120 on Thu, 12 Nov, in one payment'), findsOneWidget);
    await drag.moveTo(at(28));
    await drag.up();
    await tester.pumpAndSettle();
    expect(find.text('₹200 today, in one payment'), findsOneWidget);
  });

  testWidgets('a screen reader can step through the days', (tester) async {
    final handle = tester.ensureSemantics();
    final stores = await makeStores();
    await tester.pumpWidget(
      wrapApp(
        stores,
        CupertinoPageScaffold(
          child: MonthSkyline(
            title: 'November',
            spentPaise: 3000,
            days: [day(18, 1000, 1), day(19, 2000, 1), day(20, 0, 0)],
            now: testNow,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final node = tester.getSemantics(find.bySemanticsLabel('Spending by day'));
    expect(node.value, 'Nothing spent today');
    tester.semantics.performAction(
      find.semantics.byLabel('Spending by day'),
      SemanticsAction.decrease,
    );
    await tester.pumpAndSettle();
    expect(find.text('₹20 yesterday, in one payment'), findsOneWidget);
    handle.dispose();
  });
}
