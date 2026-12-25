import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/app.dart';
import 'package:savvo/core/strings.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/shell/glass_tab_bar.dart';

import '../helpers.dart';

void main() {
  testWidgets('floating glass bar shows four tabs and switches', (
    tester,
  ) async {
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
      ),
    );
    // The launch logo plays first, then reveals the app.
    expect(find.text(AppStrings.appTagline), findsOneWidget);
    expect(find.text('UPI expense\ntracker'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.appTagline), findsNothing);

    expect(find.byType(GlassTabBar), findsOneWidget);
    for (final label in ['Home', 'Activity', 'Insights', 'Settings']) {
      expect(find.bySemanticsLabel(label), findsWidgets);
    }

    await tester.tap(find.byIcon(CupertinoIcons.gear));
    await tester.pumpAndSettle();
    expect(find.byIcon(CupertinoIcons.gear_solid), findsOneWidget);
    expect(find.text('Monthly budget'), findsOneWidget);
  });

  testWidgets('tab bar hides on detail pages and returns on back', (
    tester,
  ) async {
    final stores = await makeStores(
      transactions: [
        Transaction(
          id: 'a',
          amountPaise: 25000,
          payee: 'Swiggy',
          category: Category.food,
          date: testNow,
        ),
      ],
    );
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

    double barOpacity() => tester
        .widget<AnimatedOpacity>(
          find.ancestor(
            of: find.byType(GlassTabBar),
            matching: find.byType(AnimatedOpacity),
          ),
        )
        .opacity;

    expect(barOpacity(), 1);
    await tester.scrollUntilVisible(
      find.text('Swiggy'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Swiggy'));
    await tester.pumpAndSettle();
    expect(find.text('Payment'), findsOneWidget);
    expect(barOpacity(), 0);

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(barOpacity(), 1);
  });
}
