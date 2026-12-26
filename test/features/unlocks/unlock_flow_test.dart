import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/features/home/home_screen.dart';
import 'package:savvo/features/unlocks/unlock_celebration.dart';

import 'package:savvo/widgets/savvo_sheet.dart';

import '../../helpers.dart';

void main() {
  Future<TestStores> pumpHome(
    WidgetTester tester, {
    int tourXp = 140,
    List<String> unlocked = const [],
  }) async {
    tester.view
      ..physicalSize = const Size(1170, 4000)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final stores = await makeStores(
      prefs: {'tour_xp': tourXp, 'unlocks': unlocked},
    );
    await tester.pumpWidget(wrapApp(stores, const HomeScreen()));
    await tester.pumpAndSettle();
    return stores;
  }

  testWidgets('with 140 XP, budget and categories are ready to unlock', (
    tester,
  ) async {
    await pumpHome(tester);
    expect(find.text('Ready to unlock · 1 more'), findsOneWidget);
    expect(find.text('Monthly budget'), findsOneWidget);
  });

  testWidgets('nothing ready, no card', (tester) async {
    await pumpHome(tester, tourXp: 40);
    expect(find.textContaining('Ready to unlock'), findsNothing);
  });

  testWidgets('claiming plays the celebration and saves the unlock', (
    tester,
  ) async {
    final stores = await pumpHome(tester);
    await tester.tap(find.text('Unlock'));
    await tester.pump();
    expect(find.byType(UnlockCelebration), findsOneWidget);
    expect(stores.settings.isUnlocked('budget'), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('Unlocked!'), findsOneWidget);
    expect(find.text('Opened at 60 XP'), findsOneWidget);

    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    expect(find.byType(UnlockCelebration), findsNothing);
    // The next one takes its place.
    expect(find.text('Ready to unlock'), findsOneWidget);
    expect(find.text('Your own categories'), findsOneWidget);
  });

  testWidgets('"Try it" opens the feature: the budget editor', (tester) async {
    await pumpHome(tester);
    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try it'));
    await tester.pumpAndSettle();
    expect(find.byType(SavvoSheet), findsOneWidget);
    expect(find.text('Monthly budget'), findsWidgets);
    expect(find.byType(CupertinoTextField), findsOneWidget);
  });
}
