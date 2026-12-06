import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/features/app_usage/app_sessions.dart';
import 'package:savvo/features/app_usage/usage_source.dart';

const gpay = 'com.google.android.apps.nbu.paisa.user';
const phonepe = 'com.phonepe.app';

final now = DateTime(2026, 11, 20, 18);

UsageEvent ev(String pkg, bool start, DateTime time) =>
    UsageEvent(packageName: pkg, start: start, time: time);

AppSession session(DateTime start, DateTime end, {String pkg = gpay}) =>
    AppSession(packageName: pkg, start: start, end: end);

Transaction paid(DateTime date, {Direction direction = Direction.debit}) =>
    Transaction(
      id: 't-${date.millisecondsSinceEpoch}',
      amountPaise: 2000,
      payee: 'Rahul',
      category: Category.other,
      date: date,
      direction: direction,
      source: TransactionSource.sms,
    );

void main() {
  group('buildSessions', () {
    test('pairs each start with its end', () {
      final s = buildSessions([
        ev(gpay, true, DateTime(2026, 11, 20, 14, 30)),
        ev(gpay, false, DateTime(2026, 11, 20, 14, 31)),
      ]);
      expect(s, [
        session(DateTime(2026, 11, 20, 14, 30), DateTime(2026, 11, 20, 14, 31)),
      ]);
      expect(s.single.appName, 'Google Pay');
    });

    test('screens moments apart in one app are one session', () {
      final s = buildSessions([
        ev(gpay, true, DateTime(2026, 11, 20, 14, 30)),
        ev(gpay, false, DateTime(2026, 11, 20, 14, 30, 20)),
        ev(gpay, true, DateTime(2026, 11, 20, 14, 30, 21)),
        ev(gpay, false, DateTime(2026, 11, 20, 14, 31)),
      ]);
      expect(s, [
        session(DateTime(2026, 11, 20, 14, 30), DateTime(2026, 11, 20, 14, 31)),
      ]);
    });

    test('popping back within 3 minutes to check is the same visit', () {
      final s = buildSessions([
        ev(gpay, true, DateTime(2026, 11, 20, 14, 30)),
        ev(gpay, false, DateTime(2026, 11, 20, 14, 31)),
        ev(gpay, true, DateTime(2026, 11, 20, 14, 33, 30)),
        ev(gpay, false, DateTime(2026, 11, 20, 14, 34)),
      ]);
      expect(s, [
        session(DateTime(2026, 11, 20, 14, 30), DateTime(2026, 11, 20, 14, 34)),
      ]);
    });

    test('visits minutes apart stay separate, per app', () {
      final s = buildSessions([
        ev(gpay, true, DateTime(2026, 11, 20, 9)),
        ev(gpay, false, DateTime(2026, 11, 20, 9, 1)),
        ev(phonepe, true, DateTime(2026, 11, 20, 9, 1, 10)),
        ev(phonepe, false, DateTime(2026, 11, 20, 9, 2)),
        ev(gpay, true, DateTime(2026, 11, 20, 11)),
        ev(gpay, false, DateTime(2026, 11, 20, 11, 1)),
      ]);
      expect(s.map((e) => e.packageName), [gpay, phonepe, gpay]);
    });

    test('an end without a start, or a start without an end, is left out', () {
      final s = buildSessions([
        ev(gpay, false, DateTime(2026, 11, 20, 9)),
        ev(phonepe, true, DateTime(2026, 11, 20, 10)),
      ]);
      expect(s, isEmpty);
    });
  });

  group('findUnloggedSessions', () {
    final s = session(
      DateTime(2026, 11, 20, 14, 30),
      DateTime(2026, 11, 20, 14, 31),
    );

    test('a session with nothing logged around it is asked about', () {
      expect(findUnloggedSessions([s], const [], now: now), [s]);
    });

    test('a payment logged during or just after it explains it', () {
      for (final at in [
        DateTime(2026, 11, 20, 14, 29),
        DateTime(2026, 11, 20, 14, 30, 40),
        DateTime(2026, 11, 20, 14, 40),
      ]) {
        expect(findUnloggedSessions([s], [paid(at)], now: now), isEmpty);
      }
    });

    test('money received (opened from a "paid you" alert) explains it', () {
      final t = paid(
        DateTime(2026, 11, 20, 14, 30),
        direction: Direction.credit,
      );
      expect(findUnloggedSessions([s], [t], now: now), isEmpty);
    });

    test('payments well before or after do not', () {
      final t = [
        paid(DateTime(2026, 11, 20, 14, 20)),
        paid(DateTime(2026, 11, 20, 14, 45)),
      ];
      expect(findUnloggedSessions([s], t, now: now), [s]);
    });

    test('too short to pay, too old, or dismissed: not asked', () {
      final glance = session(
        DateTime(2026, 11, 20, 15),
        DateTime(2026, 11, 20, 15, 0, 3),
      );
      final old = session(
        DateTime(2026, 11, 19, 10),
        DateTime(2026, 11, 19, 10, 2),
      );
      expect(findUnloggedSessions([glance, old], const [], now: now), isEmpty);
      expect(
        findUnloggedSessions([s], const [], now: now, dismissed: {s.id}),
        isEmpty,
      );
    });

    test('newest first', () {
      final later = session(
        DateTime(2026, 11, 20, 16),
        DateTime(2026, 11, 20, 16, 1),
        pkg: phonepe,
      );
      expect(findUnloggedSessions([s, later], const [], now: now), [later, s]);
    });
  });
}
