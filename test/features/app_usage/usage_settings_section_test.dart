import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/features/app_usage/usage_settings_section.dart';

import '../../helpers.dart';

void main() {
  Future<TestStores> pump(WidgetTester tester, {bool access = false}) async {
    tester.view
      ..physicalSize = const Size(1170, 2532)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final stores = await makeStores();
    stores.usageSource.access = access;
    await stores.usage.refresh();
    await tester.pumpWidget(
      wrapApp(
        stores,
        const CupertinoPageScaffold(
          child: SafeArea(child: UsageSettingsSection()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return stores;
  }

  testWidgets('off: explains, then opens Usage access', (tester) async {
    final stores = await pump(tester);
    expect(find.text('Off'), findsOneWidget);
    await tester.tap(find.text('Ask after payment app use'));
    await tester.pumpAndSettle();
    expect(find.text('Ask about money you send?'), findsOneWidget);
    await tester.tap(find.text('Open settings'));
    await tester.pumpAndSettle();
    expect(stores.usageSource.settingsOpened, 1);
  });

  testWidgets('on: goes straight to Usage access', (tester) async {
    final stores = await pump(tester, access: true);
    expect(find.text('On'), findsOneWidget);
    await tester.tap(find.text('Ask after payment app use'));
    await tester.pumpAndSettle();
    expect(stores.usageSource.settingsOpened, 1);
  });
}
