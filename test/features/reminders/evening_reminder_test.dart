import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/features/reminders/evening_reminder.dart';

final _noon = DateTime(2026, 11, 20, 12);
final _tonight = DateTime(2026, 11, 20, 21);
final _tomorrow = DateTime(2026, 11, 21, 21);

Transaction _pay({
  TransactionSource source = TransactionSource.manual,
  DateTime? date,
  Direction direction = Direction.debit,
  bool needsReview = false,
}) => Transaction(
  id: 't',
  amountPaise: 2000,
  payee: 'Chai',
  category: Category.food,
  date: date ?? DateTime(2026, 11, 20, 10),
  direction: direction,
  source: source,
  needsReview: needsReview,
);

DateTime _next(
  List<Transaction> payments, {
  DateTime? now,
  DateTime? reviewedAllAt,
  int minutes = defaultEveningReminderMinutes,
}) => nextEveningReminder(
  now: now ?? _noon,
  minutes: minutes,
  payments: payments,
  reviewedAllAt: reviewedAllAt,
);

void main() {
  test('shows tonight at 9 when nothing was added', () {
    expect(_next(const []), _tonight);
    expect(_next([_pay(source: TransactionSource.sms)]), _tonight);
  });

  test('skips today once a payment was added by hand', () {
    expect(_next([_pay()]), _tomorrow);
  });

  test("yesterday's payment or money received doesn't skip today", () {
    expect(_next([_pay(date: DateTime(2026, 11, 19, 20))]), _tonight);
    expect(_next([_pay(direction: Direction.credit)]), _tonight);
  });

  test('skips today once everything waiting was reviewed', () {
    expect(_next(const [], reviewedAllAt: _noon), _tomorrow);
  });

  test('asks again when something new is waiting after the review', () {
    expect(
      _next([
        _pay(source: TransactionSource.sms, needsReview: true),
      ], reviewedAllAt: _noon),
      _tonight,
    );
  });

  test("yesterday's review doesn't skip today", () {
    expect(
      _next(const [], reviewedAllAt: DateTime(2026, 11, 19, 22)),
      _tonight,
    );
  });

  test('moves to tomorrow once the time has passed', () {
    expect(_next(const [], now: _tonight), _tomorrow);
    expect(_next(const [], now: DateTime(2026, 11, 20, 23)), _tomorrow);
  });

  test('uses the chosen time, also over a month end', () {
    expect(
      _next(const [], minutes: 20 * 60 + 30),
      DateTime(2026, 11, 20, 20, 30),
    );
    expect(
      _next(const [], now: DateTime(2026, 11, 30, 22)),
      DateTime(2026, 12, 1, 21),
    );
  });
}
