import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/app.dart';

import '../../helpers.dart';

void main() {
  const title = 'Help Savvo catch every payment';

  Future<void> pump(WidgetTester tester, TestStores stores) async {
    tester.view
      ..physicalSize = const Size(1170, 2532)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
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
  }

  Future<void> resume(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  }

  /// Not explained for two days.
  final due = {
    'permission_prompt_ms': testNow
        .subtract(const Duration(days: 2))
        .millisecondsSinceEpoch,
  };

  testWidgets('explains everything that is off, with the privacy promise', (
    tester,
  ) async {
    final stores = await makeStores(prefs: due);
    await pump(tester, stores);
    expect(find.text(title), findsOneWidget);
    expect(find.text('Bank SMS'), findsOneWidget);
    expect(find.text('Payment app alerts'), findsOneWidget);
    expect(find.text('Money you send'), findsOneWidget);
    expect(find.textContaining('Privacy first'), findsOneWidget);

    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(find.text(title), findsNothing);
    await resume(tester);
    expect(find.text(title), findsNothing, reason: 'once a day');
  });

  testWidgets('lists only what is off, and turns to On as it is allowed', (
    tester,
  ) async {
    final stores = await makeStores(prefs: due);
    stores.usageSource.access = true;
    await stores.sms.start();
    await stores.notifications.start();
    await stores.usage.start();
    await pump(tester, stores);
    expect(find.text('Money you send'), findsNothing);
    expect(find.text('Turn on'), findsNWidgets(2));

    await tester.tap(find.text('Turn on').first);
    await tester.pumpAndSettle();
    expect(stores.sms.hasAccess, isTrue);
    expect(find.text('Turn on'), findsOneWidget);

    await tester.tap(find.text('Turn on'));
    expect(stores.notificationSource.settingsOpened, 1);
    stores.notificationSource.access = true;
    await resume(tester);
    expect(find.text('You\'re all set'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('You\'re all set'), findsNothing);
    // Let the "All caught up" toast go.
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
  });

  testWidgets('SMS allowed once but taken back in system settings', (
    tester,
  ) async {
    final stores = await makeStores(prefs: {...due, 'sms_enabled': true});
    stores.usageSource.access = true;
    stores.notificationSource.access = true;
    await pump(tester, stores);
    expect(find.text('Bank SMS'), findsOneWidget);
    expect(find.text('Turn on'), findsOneWidget);
  });

  testWidgets('nothing off, or explained today: not shown', (tester) async {
    final all = await makeStores(prefs: due);
    all.usageSource.access = true;
    all.notificationSource.access = true;
    await all.sms.enable();
    await pump(tester, all);
    expect(find.text(title), findsNothing);
  });

  testWidgets('waits for the tour', (tester) async {
    final stores = await makeStores(prefs: {...due, 'tour_done': false});
    await pump(tester, stores);
    expect(find.text(title), findsNothing);
  });
}
