import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/app.dart';
import 'package:savvo/core/strings.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/features/intro/intro_overlay.dart';
import 'package:savvo/features/intro/launch_keys.dart';
import 'package:savvo/widgets/savvo_mark.dart';

import '../helpers.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    bool onboarded = true,
    int days = 10,
  }) async {
    final stores = await makeStores(
      prefs: {'onboarding_done': onboarded},
      transactions: [
        for (var d = 1; d <= days; d++)
          Transaction(
            id: '$d',
            amountPaise: 10000 * d,
            payee: 'Swiggy',
            category: Category.food,
            date: DateTime(testNow.year, testNow.month, d, 10),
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
      ),
    );
  }

  /// The mark of the loading screen (the one painted last).
  Rect markOf(WidgetTester tester) => tester.getRect(
    find
        .descendant(
          of: find.byType(IntroOverlay),
          matching: find.byType(SavvoMark),
        )
        .last,
  );

  Future<void> play(WidgetTester tester, double part) async {
    final frames = IntroOverlay.duration.inMilliseconds * part ~/ 16;
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  testWidgets('starts where the splash leaves off and lands on the logo', (
    tester,
  ) async {
    await pump(tester);
    final screen = tester.getRect(find.byType(IntroOverlay));
    expect(markOf(tester).center, screen.center);
    expect(markOf(tester).width, 128);

    await play(tester, 0.965);
    final logo = tester.getRect(find.byKey(LaunchKeys.logo));
    expect((markOf(tester).center - logo.center).distance, lessThan(2));

    await tester.pumpAndSettle();
    expect(find.text(AppStrings.appTagline), findsNothing);
  });

  testWidgets('a tap skips to the app', (tester) async {
    await pump(tester);
    await play(tester, 0.3);
    await tester.tapAt(const Offset(100, 100));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 430));
    await tester.pump();
    expect(find.text(AppStrings.appTagline), findsNothing);
    await tester.pumpAndSettle();
  });

  testWidgets('plays with nothing logged, and before onboarding', (
    tester,
  ) async {
    await pump(tester, days: 0);
    await tester.pumpAndSettle();
    await pump(tester, onboarded: false, days: 0);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
