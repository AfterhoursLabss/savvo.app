import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/features/reminders/evening_reminder.dart';
import 'package:savvo/features/reminders/reminders.dart';

import '../../helpers.dart';

final _tonight = DateTime(2026, 11, 20, 21);
final _tomorrow = DateTime(2026, 11, 21, 21);

Transaction _sms(
  String id, {
  int paise = 42000,
  bool needsReview = false,
  Direction direction = Direction.debit,
}) => Transaction(
  id: id,
  amountPaise: paise,
  payee: 'Swiggy',
  category: needsReview ? Category.other : Category.food,
  date: testNow,
  direction: direction,
  source: TransactionSource.sms,
  needsReview: needsReview,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<TestStores> started({
    bool allowed = true,
    List<Transaction> transactions = const [],
    Map<String, Object> prefs = const {},
  }) async {
    final s = await makeStores(transactions: transactions, prefs: prefs);
    s.notifier.allowed = allowed;
    await s.reminders.start();
    addTearDown(s.reminders.dispose);
    return s;
  }

  group('evening reminder', () {
    test('is planned for the next two weeks, from tonight', () async {
      final s = await started();
      expect(s.notifier.evenings, hasLength(eveningsAhead));
      expect(s.notifier.evenings.first, _tonight);
      expect(s.notifier.evenings.last, DateTime(2026, 12, 3, 21));
    });

    test('moves to tomorrow once a payment is added by hand', () async {
      final s = await started();
      final t = await s.store.addManual(
        amountPaise: 2000,
        payee: 'Chai',
        category: Category.food,
      );
      await pumpEventQueue();
      expect(s.notifier.evenings.first, _tomorrow);

      // Undone: tonight is back.
      await s.store.delete(t.id);
      await pumpEventQueue();
      expect(s.notifier.evenings.first, _tonight);
    });

    test('moves to tomorrow once everything waiting is reviewed', () async {
      final s = await started(
        transactions: [
          _sms('a', needsReview: true),
          _sms('b', needsReview: true),
        ],
      );
      await s.store.setCategory('a', Category.food, learn: false);
      await pumpEventQueue();
      expect(s.notifier.evenings.first, _tonight);

      await s.store.setCategory('b', Category.food, learn: false);
      await pumpEventQueue();
      expect(s.notifier.evenings.first, _tomorrow);
    });

    test('follows the chosen time, and turning it off clears it', () async {
      final s = await started();
      await s.settings.setEveningReminderMinutes(20 * 60 + 15);
      await pumpEventQueue();
      expect(s.notifier.evenings.first, DateTime(2026, 11, 20, 20, 15));

      await s.reminders.turn(ReminderKind.evening, on: false);
      await pumpEventQueue();
      expect(s.notifier.evenings, isEmpty);
    });

    test('is not scheduled again when nothing changed', () async {
      final s = await started();
      final before = s.notifier.planned;
      await s.store.addAll([_sms('a')]);
      await s.reminders.refresh();
      expect(s.notifier.planned, before);
    });
  });

  group('new recaps', () {
    final week = [_sms('a'), _sms('b')];

    test('are planned once a week has enough in it, until seen', () async {
      final s = await started(transactions: week);
      expect(s.notifier.recaps, isEmpty);
      await s.store.addManual(
        amountPaise: 2000,
        payee: 'Chai',
        category: Category.food,
      );
      await pumpEventQueue();
      expect(s.notifier.recaps.single.at, DateTime(2026, 11, 23, 10));
    });

    test('stop when turned off, and when Android says no', () async {
      final s = await started(transactions: [...week, _sms('c')]);
      expect(s.notifier.recaps, hasLength(1));
      await s.reminders.turn(ReminderKind.recaps, on: false);
      await pumpEventQueue();
      expect(s.notifier.recaps, isEmpty);
      expect(s.reminders.confirmsSaved, isTrue);

      await s.reminders.turn(ReminderKind.recaps, on: true);
      await pumpEventQueue();
      expect(s.notifier.recaps, hasLength(1));
      s.notifier.allowed = false;
      await s.reminders.refresh();
      expect(s.notifier.recaps, isEmpty);
    });
  });

  group('permission', () {
    test('is never asked at launch, and nothing is planned', () async {
      final s = await started(allowed: false);
      expect(s.notifier.asked, 0);
      expect(s.notifier.evenings, isEmpty);
      expect(s.reminders.confirmsSaved, isFalse);
      expect(s.reminders.remindsEvenings, isFalse);
    });

    test('turning one on asks, and leaves the other off', () async {
      final s = await started(allowed: false);
      expect(await s.reminders.turn(ReminderKind.evening, on: true), isTrue);
      expect(s.notifier.asked, 1);
      expect(s.reminders.remindsEvenings, isTrue);
      expect(s.reminders.confirmsSaved, isFalse);
      expect(s.reminders.mentionsRecaps, isFalse);
      expect(s.notifier.evenings.first, _tonight);
    });

    test('a refusal changes nothing', () async {
      final s = await started(allowed: false);
      s.notifier.grant = false;
      expect(await s.reminders.turn(ReminderKind.saved, on: true), isFalse);
      expect(s.reminders.confirmsSaved, isFalse);
      expect(s.settings.confirmSaved, isTrue);
      expect(s.notifier.evenings, isEmpty);
    });

    test('taken back in system settings: everything stops', () async {
      final s = await started();
      s.notifier.allowed = false;
      await s.reminders.refresh();
      expect(s.notifier.evenings, isEmpty);
      await s.reminders.paymentsSaved([_sms('a')]);
      expect(s.confirmationTimer.restarts, 0);
    });

    test('a phone that fails never throws', () async {
      final s = await makeStores();
      s.notifier.broken = true;
      await s.reminders.start();
      addTearDown(s.reminders.dispose);
      expect(s.reminders.isAllowed, isFalse);
    });
  });

  group('saved payments', () {
    test('each save starts the wait over and joins the same list', () async {
      final s = await started();
      await s.reminders.paymentsSaved([_sms('a')]);
      await s.reminders.paymentsSaved([_sms('b'), _sms('c')]);
      expect(s.confirmationTimer.restarts, 2);
      expect(await s.settings.takePaymentsToConfirm(), ['a', 'b', 'c']);
    });

    test('money received starts nothing', () async {
      final s = await started();
      await s.reminders.paymentsSaved([_sms('a', direction: Direction.credit)]);
      expect(s.confirmationTimer.restarts, 0);
    });

    test('turned off starts nothing', () async {
      final s = await started();
      await s.reminders.turn(ReminderKind.saved, on: false);
      await s.reminders.paymentsSaved([_sms('a')]);
      expect(s.confirmationTimer.restarts, 0);
    });
  });
}
