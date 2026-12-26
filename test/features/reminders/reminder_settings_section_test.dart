import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/features/reminders/reminder_settings_section.dart';

import '../../helpers.dart';

void main() {
  Future<TestStores> pump(WidgetTester tester, {bool allowed = false}) async {
    final s = await makeStores();
    s.notifier.allowed = allowed;
    await s.reminders.start();
    addTearDown(s.reminders.dispose);
    await tester.pumpWidget(
      wrapApp(
        s,
        CupertinoPageScaffold(
          child: ListView(children: const [ReminderSettingsSection()]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return s;
  }

  Finder switchOf(String title) => find.descendant(
    of: find.widgetWithText(CupertinoListTile, title),
    matching: find.byType(CupertinoSwitch),
  );
  bool isOn(WidgetTester tester, String title) =>
      tester.widget<CupertinoSwitch>(switchOf(title)).value;

  testWidgets('all show off until allowed; turning one on asks', (
    tester,
  ) async {
    final s = await pump(tester);
    expect(isOn(tester, 'Confirm saved payments'), isFalse);
    expect(isOn(tester, 'Evening reminder'), isFalse);
    expect(isOn(tester, 'New recaps'), isFalse);
    expect(find.text('Reminder time'), findsNothing);

    await tester.tap(switchOf('Evening reminder'));
    await tester.pumpAndSettle();
    expect(s.notifier.asked, 1);
    expect(isOn(tester, 'Evening reminder'), isTrue);
    expect(isOn(tester, 'Confirm saved payments'), isFalse);
    expect(isOn(tester, 'New recaps'), isFalse);
    expect(find.text('9:00 PM'), findsOneWidget);

    await tester.tap(switchOf('New recaps'));
    await tester.pumpAndSettle();
    expect(s.notifier.asked, 1);
    expect(isOn(tester, 'New recaps'), isTrue);
    expect(isOn(tester, 'Evening reminder'), isTrue);
  });

  testWidgets('refused: explains, and finishes after system settings', (
    tester,
  ) async {
    final s = await pump(tester);
    s.notifier.grant = false;
    await tester.tap(switchOf('Confirm saved payments'));
    await tester.pumpAndSettle();
    expect(find.text('Allow notifications in Settings'), findsOneWidget);
    await tester.tap(find.text('Open settings'));
    await tester.pumpAndSettle();
    expect(s.notifier.settingsOpened, 1);

    s.notifier.allowed = true;
    s.reminders.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(isOn(tester, 'Confirm saved payments'), isTrue);
    expect(isOn(tester, 'Evening reminder'), isFalse);
  });

  testWidgets('turning off never asks; the time opens a picker', (
    tester,
  ) async {
    final s = await pump(tester, allowed: true);
    await tester.tap(find.text('Reminder time'));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoDatePicker), findsOneWidget);
    await tester.tapAt(const Offset(200, 50));
    await tester.pumpAndSettle();
    expect(s.settings.eveningReminderMinutes, 21 * 60);

    await tester.tap(switchOf('Evening reminder'));
    await tester.pumpAndSettle();
    expect(s.notifier.asked, 0);
    expect(s.notifier.evenings, isEmpty);
    expect(find.text('Reminder time'), findsNothing);
  });
}
