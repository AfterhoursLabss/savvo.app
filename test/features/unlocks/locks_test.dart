import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/features/categories/categories_screen.dart';
import 'package:savvo/features/home/home_screen.dart';
import 'package:savvo/features/insights/insights_screen.dart';
import 'package:savvo/features/settings/settings_screen.dart';

import '../../helpers.dart';

/// Locked features (nothing claimed, little XP) point to how to unlock them.
void main() {
  Future<TestStores> pump(
    WidgetTester tester,
    Widget screen, {
    int tourXp = 0,
  }) async {
    tester.view
      ..physicalSize = const Size(1170, 5000)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final stores = await makeStores(
      prefs: {'tour_xp': tourXp, 'unlocks': <String>[]},
    );
    await tester.pumpWidget(wrapApp(stores, screen));
    await tester.pumpAndSettle();
    return stores;
  }

  testWidgets('Home: a lock instead of the budget ring', (tester) async {
    await pump(tester, const HomeScreen());
    expect(find.text('Budget opens at 60 XP'), findsOneWidget);
    expect(find.textContaining('left of'), findsNothing);

    await tester.tap(find.byIcon(CupertinoIcons.lock_fill).first);
    await tester.pumpAndSettle();
    expect(find.text('Opens at 60 XP · 60 XP to go'), findsOneWidget);
    expect(find.text('Take the tour'), findsOneWidget);
  });

  testWidgets('enough XP: the locked sheet offers Unlock now', (tester) async {
    final stores = await pump(tester, const HomeScreen(), tourXp: 140);
    await tester.tap(find.byIcon(CupertinoIcons.lock_fill).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unlock now'));
    await tester.pumpAndSettle();
    expect(stores.settings.isUnlocked('budget'), isTrue);
    expect(find.text('Unlocked!'), findsOneWidget);
  });

  testWidgets('Settings: budget and payday show the XP they need', (
    tester,
  ) async {
    await pump(tester, const SettingsScreen());
    expect(find.text('60 XP'), findsOneWidget);
    expect(find.text('200 XP'), findsOneWidget);
    await tester.tap(find.text('Month starts on'));
    await tester.pumpAndSettle();
    expect(find.text('Payday month'), findsOneWidget);
    expect(find.byType(CupertinoPicker), findsNothing);
  });

  testWidgets('Insights: Week and Year wait for Insights history', (
    tester,
  ) async {
    await pump(tester, const InsightsScreen());
    await tester.tap(find.text('Year'));
    await tester.pumpAndSettle();
    expect(find.text('Insights history'), findsOneWidget);
    expect(find.text('Opens at 260 XP · 260 XP to go'), findsOneWidget);
  });

  testWidgets('Categories: + explains how to unlock your own', (tester) async {
    await pump(tester, const CategoriesScreen());
    expect(find.text('140 XP'), findsOneWidget);
    await tester.tap(find.text('New category'));
    await tester.pumpAndSettle();
    expect(find.text('Your own categories'), findsOneWidget);
  });
}
