import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/app.dart';
import 'package:savvo/core/strings.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/features/quick_add/quick_add_launches.dart';
import 'package:savvo/shell/app_shell.dart';

import '../../helpers.dart';

void main() {
  Future<TestStores> pumpFresh(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(1170, 2532)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final stores = await makeStores(
      prefs: {'onboarding_done': false, 'tour_done': true},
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
    return stores;
  }

  testWidgets(
    'first run walks through welcome, SMS, alerts, usage and income',
    (tester) async {
      final stores = await pumpFresh(tester);
      expect(find.text(AppStrings.appTagline), findsOneWidget);
      expect(find.text('UPI expense\ntracker'), findsOneWidget);
      // The name large, the tagline right under it.
      expect(
        tester.getTopLeft(find.text(AppStrings.appTagline)).dy,
        greaterThan(tester.getBottomLeft(find.text('savvo')).dy),
      );
      expect(find.byType(AppShell), findsNothing);

      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();
      expect(find.text('Your money stays on your phone'), findsOneWidget);
      await tester.tap(find.text('Turn on bank SMS'));
      await tester.pumpAndSettle();
      expect(stores.settings.smsEnabled, isTrue);

      // Payment app alerts, for small payments banks don't text about.
      expect(find.text('Catch the small ones too'), findsOneWidget);
      await tester.tap(find.text('Allow payment alerts'));
      await tester.pumpAndSettle();
      expect(stores.notificationSource.settingsOpened, 1);

      // Usage access, for money sent with apps that don't alert about it.
      expect(find.text('And money you send'), findsOneWidget);
      await tester.tap(find.text('Allow usage access'));
      await tester.pumpAndSettle();
      expect(stores.usageSource.settingsOpened, 1);

      // Savvo's own notifications: explained first, then asked once.
      expect(find.text('A quiet note, now and then'), findsOneWidget);
      expect(stores.notifier.asked, 0);
      await tester.tap(find.text('Allow notifications'));
      await tester.pumpAndSettle();
      expect(stores.notifier.asked, 1);
      expect(stores.reminders.confirmsSaved, isTrue);
      expect(stores.reminders.remindsEvenings, isTrue);

      expect(find.text('Skip for now'), findsOneWidget);
      await tester.enterText(find.byType(CupertinoTextField), '50000');
      await tester.pumpAndSettle();
      // Income is the last step: a budget is an XP unlock now.
      await tester.tap(find.text('Start using Savvo'));
      await tester.pumpAndSettle();

      expect(stores.settings.onboardingDone, isTrue);
      expect(stores.settings.monthlyIncomePaise, 5000000);
      expect(stores.settings.hasBudget, isFalse);
      expect(find.byType(AppShell), findsOneWidget);
    },
  );

  testWidgets('Skip goes straight to the app', (tester) async {
    final stores = await pumpFresh(tester);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(stores.settings.onboardingDone, isTrue);
    expect(stores.settings.hasIncome, isFalse);
    expect(find.byType(AppShell), findsOneWidget);
  });

  testWidgets('a widget tap during onboarding opens Quick add after it', (
    tester,
  ) async {
    await pumpFresh(tester);
    QuickAddLaunches.reset();
    QuickAddLaunches.deliver(Category.travel);
    await tester.pumpAndSettle();
    expect(find.text('Quick add'), findsNothing);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Quick add'), findsOneWidget);
    await tester.enterText(find.byType(CupertinoTextField), '60');
    await tester.pump();
    expect(find.text('Travel · today'), findsOneWidget);

    // Tapped again with the sheet still open: replaced, not stacked.
    QuickAddLaunches.deliver(Category.food);
    await tester.pumpAndSettle();
    expect(find.text('Quick add'), findsOneWidget);
    await tester.enterText(find.byType(CupertinoTextField), '40');
    await tester.pump();
    expect(find.text('Food · today'), findsOneWidget);
  });
}
