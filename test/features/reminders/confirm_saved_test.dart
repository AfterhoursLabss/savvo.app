import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/features/reminders/confirm_saved.dart';
import 'package:savvo/features/reminders/local_notifier.dart';
import 'package:savvo/features/sms/sms_importer.dart';

import '../../helpers.dart';

/// Made-up HDFC message received [ago].
SmsMessage _paid(int rupees, String shop, String ref, Duration ago) {
  final at = DateTime.now().subtract(ago);
  return SmsMessage(
    sender: 'JD-HDFCBK-S',
    body:
        'Sent Rs.$rupees.00 From HDFC Bank A/C *4821 To $shop '
        'On ${at.day}/${at.month}/${at.year % 100} Ref $ref',
    received: at,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Savvo closed: SMS on, last scanned an hour ago.
  Future<TestStores> closed({Map<String, Object> prefs = const {}}) async {
    final s = await makeStores(
      now: DateTime.now(), // SmsSync reads the real clock
      prefs: {
        'sms_enabled': true,
        'sms_last_scan_ms': DateTime.now()
            .subtract(const Duration(hours: 1))
            .millisecondsSinceEpoch,
        ...prefs,
      },
    );
    s.smsSource.grantInSettings();
    s.notifier.allowed = true;
    return s;
  }

  Future<void> run(TestStores s, {LocalNotifier? notifier}) =>
      confirmSavedPayments(
        store: s.store,
        settings: s.settings,
        sms: s.sms,
        notifier: notifier ?? s.notifier,
      );

  test('one SMS: logs it and confirms it, opening the payment', () async {
    final s = await closed();
    s.smsSource.inbox.add(
      _paid(420, 'SWIGGY', '629100000001', const Duration(minutes: 2)),
    );
    await run(s);
    final t = s.store.transactions.single;
    final (confirmation, payload) = s.notifier.shown.single;
    expect(confirmation.title, '₹420 saved');
    expect(confirmation.body, 'Swiggy · Food. Tap to change.');
    expect(payload, 'payment:${t.id}');
    expect(await s.settings.takeSavedInBackground(), isTrue);
  });

  test('several SMS: one notification with the total', () async {
    final s = await closed();
    s.smsSource.inbox.addAll([
      _paid(420, 'SWIGGY', '629100000001', const Duration(minutes: 4)),
      _paid(800, 'ZOMATO', '629100000002', const Duration(minutes: 3)),
      _paid(20, 'KUMAR GENERAL STORE', '629100000003', Duration.zero),
    ]);
    await run(s);
    final (confirmation, payload) = s.notifier.shown.single;
    expect(confirmation.title, '3 payments saved');
    expect(confirmation.body, '₹1,240 total. Tap to review.');
    expect(payload, 'list');
  });

  test('plans the next recap, in case Savvo stays closed until then', () async {
    for (final on in [true, false]) {
      final s = await closed(prefs: {'recap_notes': on});
      s.smsSource.inbox.addAll([
        _paid(420, 'SWIGGY', '629100000001', const Duration(minutes: 4)),
        _paid(800, 'ZOMATO', '629100000002', const Duration(minutes: 3)),
        _paid(20, 'KUMAR GENERAL STORE', '629100000003', Duration.zero),
      ]);
      s.notifier.recaps = const [];
      await run(s);
      expect(s.notifier.shown, hasLength(1));
      expect(s.notifier.recaps, hasLength(on ? 1 : 0));
    }
  });

  test('payments logged while Savvo was open join in, once', () async {
    final s = await closed();
    final open = _paid(420, 'SWIGGY', '629100000001', Duration.zero);
    final result = await SmsImporter(s.store).import([open]);
    s.smsSource.inbox.add(open);
    await s.settings.addPaymentsToConfirm([for (final t in result.saved) t.id]);
    await run(s);
    expect(s.notifier.shown.single.$1.title, '₹420 saved');

    // Nothing new: the next run is silent.
    await run(s);
    expect(s.notifier.shown, hasLength(1));
  });

  test('a payment deleted while waiting is not confirmed', () async {
    final s = await closed(prefs: {'sms_enabled': false});
    final result = await SmsImporter(
      s.store,
    ).import([_paid(420, 'SWIGGY', '629100000001', Duration.zero)]);
    await s.settings.addPaymentsToConfirm([for (final t in result.saved) t.id]);
    await s.store.delete(result.saved.single.id);
    await run(s);
    expect(s.notifier.shown, isEmpty);
  });

  test('turned off, in Savvo or in Android: silent, nothing kept', () async {
    for (final off in ['savvo', 'android']) {
      final s = await closed(prefs: {'confirm_saved_payments': off != 'savvo'});
      s.notifier.allowed = off != 'android';
      s.smsSource.inbox.add(
        _paid(420, 'SWIGGY', '629100000001', Duration.zero),
      );
      await s.settings.addPaymentsToConfirm(['x']);
      await run(s);
      expect(s.notifier.shown, isEmpty, reason: off);
      expect(await s.settings.takePaymentsToConfirm(), isEmpty, reason: off);
    }
  });

  test('never does the first import of old SMS', () async {
    final fresh = await makeStores(prefs: {'sms_enabled': true});
    fresh.smsSource
      ..grantInSettings()
      ..inbox.add(
        _paid(420, 'SWIGGY', '629100000001', const Duration(days: 30)),
      );
    fresh.notifier.allowed = true;
    await run(fresh);
    expect(fresh.store.transactions, isEmpty);
    expect(fresh.notifier.shown, isEmpty);
    expect(fresh.settings.lastSmsScan, isNull);
  });

  test('a message that is no payment shows nothing', () async {
    final s = await closed();
    s.smsSource.inbox.add(
      SmsMessage(
        sender: 'VM-HDFCBK',
        body: 'Your OTP is 123456',
        received: DateTime.now(),
      ),
    );
    await run(s);
    expect(s.notifier.shown, isEmpty);
  });
}
