import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/settings_store.dart';
import 'package:savvo/features/settings/settings_screen.dart';

import '../helpers.dart';

void main() {
  testWidgets('editing the monthly budget saves it', (tester) async {
    final stores = await makeStores();
    await tester.pumpWidget(wrapApp(stores, const SettingsScreen()));

    expect(find.text('₹30,000'), findsOneWidget);
    await tester.ensureVisible(find.text('Monthly budget'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Monthly budget'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(CupertinoTextField), '25000');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(stores.settings.monthlyBudgetPaise, 2500000);
    expect(find.text('₹25,000'), findsOneWidget);
  });

  testWidgets('monthly income can be set and removed', (tester) async {
    final stores = await makeStores();
    await tester.pumpWidget(wrapApp(stores, const SettingsScreen()));

    expect(find.text('Not set'), findsOneWidget);
    await tester.tap(find.text('Monthly income'));
    await tester.pumpAndSettle();
    expect(find.text('Add an amount to save'), findsOneWidget);
    await tester.enterText(find.byType(CupertinoTextField), '45000');
    await tester.pump();
    expect(find.text('45,000'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(stores.settings.monthlyIncomePaise, 4500000);
    expect(find.text('₹45,000'), findsOneWidget);

    await tester.tap(find.text('Monthly income'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(stores.settings.hasIncome, isFalse);
  });

  testWidgets('picking Dark saves the theme', (tester) async {
    final stores = await makeStores();
    await tester.pumpWidget(wrapApp(stores, const SettingsScreen()));

    expect(stores.settings.themeMode, AppThemeMode.system);
    await tester.tap(find.bySemanticsLabel('Dark appearance'));
    await tester.pumpAndSettle();
    expect(stores.settings.themeMode, AppThemeMode.dark);
  });

  testWidgets('Savvo text style is the default; System can be picked', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1170, 4000)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final stores = await makeStores();
    await tester.pumpWidget(wrapApp(stores, const SettingsScreen()));

    expect(stores.settings.font, AppFont.savvo);
    await tester.tap(find.bySemanticsLabel('System text style'));
    await tester.pumpAndSettle();
    expect(stores.settings.font, AppFont.system);
  });

  test('theme and budget survive a reload', () async {
    final first = await makeStores();
    await first.settings.setThemeMode(AppThemeMode.light);
    await first.settings.setMonthlyBudget(1234500);
    await first.settings.setFont(AppFont.system);

    final reloaded = await SettingsStore.load();
    expect(reloaded.themeMode, AppThemeMode.light);
    expect(reloaded.monthlyBudgetPaise, 1234500);
    expect(reloaded.font, AppFont.system);
  });
}
