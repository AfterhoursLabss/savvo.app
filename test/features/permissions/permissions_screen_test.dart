import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/features/permissions/permissions_screen.dart';
import 'package:savvo/features/settings/settings_screen.dart';
import 'package:savvo/features/sms/sms_importer.dart';

import '../../helpers.dart';

void main() {
  Future<TestStores> pump(
    WidgetTester tester,
    Widget screen, {
    bool on = false,
  }) async {
    tester.view
      ..physicalSize = const Size(1170, 5400)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = await makeStores();
    if (on) {
      await s.settings.setSmsEnabled(true);
      await s.smsSource.requestPermission();
      await s.sms.refreshAccess();
      s.notificationSource.access = true;
      await s.notifications.refresh();
      s.usageSource.access = true;
      await s.usage.refresh();
      s.notifier.allowed = true;
    }
    await s.reminders.start();
    addTearDown(s.reminders.dispose);
    await tester.pumpWidget(wrapApp(s, screen));
    await tester.pumpAndSettle();
    return s;
  }

  testWidgets('Settings has one Permissions row that opens the page', (
    tester,
  ) async {
    await pump(tester, const SettingsScreen());
    expect(find.text('0 of 4 on'), findsOneWidget);
    expect(find.text('Bank SMS'), findsNothing);
    expect(find.text('Payment app alerts'), findsNothing);
    expect(find.text('Scan bank SMS now'), findsNothing);

    await tester.tap(find.text('Permissions'));
    await tester.pumpAndSettle();
    expect(find.text('Bank SMS'), findsOneWidget);
    expect(find.text('Payment app alerts'), findsOneWidget);
    expect(find.text('Money you send'), findsOneWidget);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.textContaining('Privacy first'), findsOneWidget);
  });

  testWidgets('with everything on, Settings says so and can scan', (
    tester,
  ) async {
    final s = await pump(tester, const SettingsScreen(), on: true);
    expect(find.text('All on'), findsOneWidget);

    s.smsSource.inbox.add(
      SmsMessage(
        sender: 'JD-HDFCBK-S',
        body:
            'Sent Rs.250.00 From HDFC Bank A/C *4821 To KUMAR GENERAL STORE '
            'On 22/12/26 Ref 629100004321',
        received: DateTime.now(),
      ),
    );
    await tester.tap(find.text('Scan bank SMS now'));
    await tester.pumpAndSettle();
    expect(find.text('Added 1 payment from 1 bank'), findsOneWidget);

    await tester.tap(find.text('Banks detected'));
    await tester.pumpAndSettle();
    expect(find.text('HDFC Bank'), findsOneWidget);
  });

  testWidgets('SMS taken back in Android shows as off', (tester) async {
    final s = await pump(tester, const PermissionsScreen());
    await s.settings.setSmsEnabled(true);
    await tester.pumpAndSettle();
    expect(
      tester.widget<CupertinoSwitch>(find.byType(CupertinoSwitch)).value,
      isFalse,
    );
  });

  testWidgets('Notifications asks first, then opens Android settings', (
    tester,
  ) async {
    final s = await pump(tester, const PermissionsScreen());
    await tester.tap(find.text('Notifications'));
    await tester.pumpAndSettle();
    expect(s.notifier.asked, 1);
    expect(s.notifier.settingsOpened, 0);
    expect(s.reminders.confirmsSaved, isTrue);
    expect(s.reminders.remindsEvenings, isTrue);

    await tester.tap(find.text('Notifications'));
    await tester.pumpAndSettle();
    expect(s.notifier.asked, 1);
    expect(s.notifier.settingsOpened, 1);
  });

  testWidgets('Notifications refused: says where to allow them', (
    tester,
  ) async {
    final s = await pump(tester, const PermissionsScreen());
    s.notifier.grant = false;
    await tester.tap(find.text('Notifications'));
    await tester.pumpAndSettle();
    expect(find.text('Allow notifications in Settings'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(s.notifier.settingsOpened, 0);
  });
}
