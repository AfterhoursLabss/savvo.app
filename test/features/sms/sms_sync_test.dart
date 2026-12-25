import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/app.dart';
import 'package:savvo/features/activity/activity_screen.dart';
import 'package:savvo/features/settings/settings_screen.dart';
import 'package:savvo/features/sms/sms_importer.dart';

import '../../helpers.dart';

SmsMessage hdfc(DateTime at, {String ref = '629100004321'}) => SmsMessage(
  sender: 'JD-HDFCBK-S',
  body:
      'Sent Rs.232.00 From HDFC Bank A/C *4821 To KUMAR GENERAL STORE '
      'On ${at.day}/${at.month}/${at.year % 100} Ref $ref',
  received: at,
);

void main() {
  testWidgets('turning on SMS imports the inbox and lists banks', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1170, 5000)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final stores = await makeStores();
    stores.smsSource.inbox.addAll([
      hdfc(DateTime.now().subtract(const Duration(days: 3))),
      SmsMessage(
        sender: 'AX-AXISBK-S',
        body:
            'INR 899.00 debited A/c no. XX5555 14-10-26, 18:45:10 '
            'UPI/P2M/401234567896/ZOMATO Not you? SMS BLOCKUPI',
        received: DateTime.now().subtract(const Duration(days: 1)),
      ),
      SmsMessage(
        sender: 'VM-HDFCBK',
        body: 'Your OTP is 123456',
        received: DateTime.now(),
      ),
    ]);
    await tester.pumpWidget(wrapApp(stores, const SettingsScreen()));

    await tester.tap(find.byType(CupertinoSwitch).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Allow'));
    await tester.pumpAndSettle();

    expect(stores.settings.smsEnabled, isTrue);
    expect(stores.store.transactions.length, 2);
    expect(find.text('Added 2 payments from 2 banks'), findsOneWidget);

    await tester.tap(find.text('Banks detected'));
    await tester.pumpAndSettle();
    expect(find.text('HDFC Bank'), findsOneWidget);
    expect(find.text('Axis Bank'), findsOneWidget);
  });

  testWidgets('a bank SMS arriving while open is logged with a toast', (
    tester,
  ) async {
    final stores = await makeStores();
    await stores.settings.setSmsEnabled(true);
    await stores.smsSource.requestPermission();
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
    await stores.sms.start();
    await tester.pumpAndSettle();

    stores.smsSource.receive(hdfc(DateTime.now(), ref: '629100009999'));
    await tester.pumpAndSettle();

    expect(stores.store.transactions.single.payee, 'Kumar General Store');
    expect(find.text('₹232 · Kumar General Store · Groceries'), findsOneWidget);
    stores.sms.dispose();
  });

  testWidgets('blocked permission explains and finishes after Settings', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1170, 5000)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final stores = await makeStores();
    stores.smsSource.grant = false;
    await tester.pumpWidget(wrapApp(stores, const SettingsScreen()));

    await tester.tap(find.byType(CupertinoSwitch).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Allow'));
    await tester.pumpAndSettle();
    expect(stores.settings.smsEnabled, isFalse);
    expect(find.text('Allow SMS in Settings'), findsOneWidget);

    // Open settings → user allows SMS there → comes back → it finishes.
    await tester.tap(find.text('Open settings'));
    await tester.pumpAndSettle();
    expect(stores.smsSource.settingsOpened, 1);

    stores.smsSource
      ..inbox.add(hdfc(DateTime.now()))
      ..grantInSettings();
    stores.sms.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(stores.settings.smsEnabled, isTrue);
    expect(stores.store.transactions.length, 1);
    expect(find.text('Added 1 payment from 1 bank'), findsOneWidget);
  });

  testWidgets('a deleted payment stays deleted on the next scan', (
    tester,
  ) async {
    final stores = await makeStores(prefs: {'sms_enabled': true});
    final arrived = DateTime.now().subtract(const Duration(hours: 1));
    stores.smsSource.grantInSettings();
    late BuildContext context;
    await tester.pumpWidget(
      wrapApp(
        stores,
        Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );
    // Logged live; the inbox copy has a slightly different time.
    await SmsImporter(stores.store).import([hdfc(arrived)]);
    stores.smsSource.inbox.add(hdfc(arrived.add(const Duration(seconds: 4))));

    final t = stores.store.transactions.single;
    deleteWithUndo(context, t);
    await tester.pumpAndSettle();
    await stores.sms.syncNow();
    expect(stores.store.transactions, isEmpty);

    // A new payment to the same shop is still logged.
    stores.smsSource.inbox.add(hdfc(DateTime.now(), ref: '629100005555'));
    await stores.sms.syncNow();
    expect(stores.store.transactions, hasLength(1));

    // Undo brings the first one back, for good.
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(stores.store.transactions, hasLength(2));
    expect(stores.settings.deletedSms, isEmpty);
    await tester.pumpAndSettle();
  });
}
