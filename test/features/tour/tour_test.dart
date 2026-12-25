import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/widgets/savvo_mark.dart';
import 'package:savvo/app.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/features/tour/progress_sheet.dart';
import 'package:savvo/features/tour/quests_card.dart';
import 'package:savvo/features/tour/tour_overlay.dart';

import '../../helpers.dart';

void main() {
  Future<TestStores> pumpApp(
    WidgetTester tester,
    Map<String, Object> prefs,
  ) async {
    tester.view
      ..physicalSize = const Size(1170, 2532)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final stores = await makeStores(
      prefs: prefs,
      transactions: [
        Transaction(
          id: 'a',
          amountPaise: 2500000,
          payee: 'Rent',
          category: Category.home,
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
    await _settle(tester);
    return stores;
  }

  testWidgets('tour spotlights each part, earns XP and unlocks a badge', (
    tester,
  ) async {
    final stores = await pumpApp(tester, {
      'tour_done': false,
      'quests_hidden': false,
    });
    expect(find.byType(TourOverlay), findsOneWidget);
    expect(find.text('Your month at a glance'), findsOneWidget);
    expect(find.text('+20 XP'), findsOneWidget);

    for (final title in [
      "What's left of your income",
      'Savvo noticed',
      'Add in a second',
      'Every payment',
      'Where it all goes',
    ]) {
      await tester.tap(
        find.text(title == 'Where it all goes' ? 'Next' : 'Next'),
      );
      await _settle(tester);
      expect(find.text(title), findsWidgets, reason: title);
    }
    await tester.tap(find.text('Finish'));
    await _settle(tester);
    expect(find.text('Badge unlocked'), findsOneWidget);
    // The badge circle is mint: the logo's top half turns white to show.
    expect(
      tester.widget<SavvoMark>(find.byType(SavvoMark).last).onMint,
      isTrue,
    );
    expect(find.text(TourOverlay.badge), findsOneWidget);

    await tester.tap(find.text("Let's go"));
    await _settle(tester);
    expect(stores.settings.tourDone, isTrue);
    expect(find.byType(TourOverlay), findsNothing);
    expect(find.text('Getting started'), findsOneWidget);
    // XP is saved and shows on Home.
    expect(stores.settings.tourXp, 140);
    expect(find.byType(XpChip, skipOffstage: false), findsOneWidget);
  });

  testWidgets('Skip tour ends it straight away', (tester) async {
    final stores = await pumpApp(tester, {'tour_done': false});
    await tester.tap(find.text('Skip tour'));
    await _settle(tester);
    expect(stores.settings.tourDone, isTrue);
    expect(stores.settings.tourXp, 0, reason: 'no XP for skipping');
    expect(find.byType(TourOverlay), findsNothing);
  });

  testWidgets('quests tick themselves off from real app state', (tester) async {
    final stores = await pumpApp(tester, {'quests_hidden': false});
    expect(find.byType(QuestsCard), findsOneWidget);
    // The seeded payment was added by hand, so that quest is done.
    expect(find.text('20 / 100 XP'), findsOneWidget);

    await stores.settings.setMonthlyIncome(4000000);
    await stores.settings.setInsightsVisited();
    await _settle(tester);
    expect(find.text('60 / 100 XP'), findsOneWidget);

    // Quests earn the XP for unlocks: no closing until they're all done.
    expect(find.bySemanticsLabel('Close getting started'), findsNothing);
  });

  testWidgets('closed early before this update: shows again until done', (
    tester,
  ) async {
    await pumpApp(tester, {'quests_hidden': true});
    expect(find.byType(QuestsCard), findsOneWidget);
  });

  testWidgets('replaying the tour keeps XP instead of adding or resetting', (
    tester,
  ) async {
    final stores = await pumpApp(tester, {'tour_done': false, 'tour_xp': 140});
    final before = stores.settings.tourXp;
    expect(find.text('✓ Earned'), findsOneWidget);
    await tester.tap(find.text('Skip tour'));
    await _settle(tester);
    expect(stores.settings.tourXp, before);

    // The progress sheet lists the saved badge.
    await tester.tap(find.byType(XpChip));
    await _settle(tester);
    expect(find.textContaining('Level 2'), findsWidgets);
    expect(find.text('Sharp Eye'), findsOneWidget);
  });
}

/// Pumps two seconds of frames (the tour's own animations).
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
