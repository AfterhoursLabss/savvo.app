import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/features/home/balance_gaps.dart';

/// Made-up accounts and balances.
void main() {
  final now = DateTime(2026, 11, 20, 18);
  final day = DateTime(2026, 11, 20);

  Transaction sms(
    String id,
    int rupees, {
    required int hour,
    int? balance,
    Direction direction = Direction.debit,
    String account = '1234',
    bool excluded = false,
  }) => Transaction(
    id: id,
    amountPaise: rupees * 100,
    payee: 'Payee $id',
    category: Category.other,
    date: day.add(Duration(hours: hour)),
    direction: direction,
    source: TransactionSource.sms,
    bank: 'HDFC Bank',
    account: account,
    balancePaise: balance == null ? null : balance * 100,
    excluded: excluded,
  );

  Transaction app(String id, int rupees, {required int hour}) => Transaction(
    id: id,
    amountPaise: rupees * 100,
    payee: 'Chai',
    category: Category.food,
    date: day.add(Duration(hours: hour)),
    source: TransactionSource.notification,
    app: 'Google Pay',
  );

  test('a ₹120 drop with no logged payment is a gap', () {
    final gaps = findBalanceGaps([
      sms('a', 500, hour: 9, balance: 10000),
      // ₹300 + ₹120 left: the ₹120 had no SMS.
      sms('b', 300, hour: 17, balance: 9580),
    ], now: now);
    expect(gaps, hasLength(1));
    final g = gaps.single;
    expect(g.amountPaise, 12000);
    expect(g.accountLabel, 'HDFC Bank XX1234');
    expect(g.since, day.add(const Duration(hours: 9)));
    expect(g.until, day.add(const Duration(hours: 17)));
  });

  test('balances that add up are no gap (credits too)', () {
    expect(
      findBalanceGaps([
        sms('a', 500, hour: 9, balance: 10000),
        sms('c', 2000, hour: 12, direction: Direction.credit),
        sms('b', 300, hour: 17, balance: 11700),
      ], now: now),
      isEmpty,
    );
  });

  test('payments left out of totals still moved the balance', () {
    expect(
      findBalanceGaps([
        sms('a', 500, hour: 9, balance: 10000),
        sms('t', 1000, hour: 10, excluded: true),
        sms('b', 300, hour: 17, balance: 8700),
      ], now: now),
      isEmpty,
    );
  });

  test('₹1 or less is rounding, not a gap', () {
    expect(
      findBalanceGaps([
        sms('a', 500, hour: 9, balance: 10000),
        sms('b', 300, hour: 17, balance: 9699),
      ], now: now),
      isEmpty,
    );
  });

  test('app-alert payments explain the gap, each only once', () {
    final all = [
      sms('a', 500, hour: 9, balance: 10000),
      app('chai', 40, hour: 11),
      app('auto', 80, hour: 12),
      sms('b', 300, hour: 17, balance: 9580),
    ];
    expect(findBalanceGaps(all, now: now), isEmpty);

    // Only the chai was logged: ₹80 still missing.
    final gaps = findBalanceGaps([all[0], all[1], all[3]], now: now);
    expect(gaps.single.amountPaise, 8000);
  });

  test('hand-added cash spends do not hide a gap', () {
    final gaps = findBalanceGaps([
      sms('a', 500, hour: 9, balance: 10000),
      Transaction(
        id: 'm',
        amountPaise: 12000,
        payee: 'Cash chai',
        category: Category.food,
        date: day.add(const Duration(hours: 11)),
      ),
      sms('b', 300, hour: 17, balance: 9580),
    ], now: now);
    expect(gaps.single.amountPaise, 12000);
  });

  test('added from the gap card for that account closes it', () {
    final gaps = findBalanceGaps([
      sms('a', 500, hour: 9, balance: 10000),
      Transaction(
        id: 'm',
        amountPaise: 12000,
        payee: 'Expense',
        category: Category.food,
        date: day.add(const Duration(hours: 17)),
        bank: 'HDFC Bank',
        account: '1234',
      ),
      sms('b', 300, hour: 17, balance: 9580),
    ], now: now);
    expect(gaps, isEmpty);
  });

  test('added from a "Did you pay?" card (paid with an app) closes it', () {
    final gaps = findBalanceGaps([
      sms('a', 500, hour: 9, balance: 10000),
      Transaction(
        id: 'm',
        amountPaise: 12000,
        payee: 'Rahul',
        category: Category.other,
        date: day.add(const Duration(hours: 11)),
        app: 'Google Pay',
      ),
      sms('b', 300, hour: 17, balance: 9580),
    ], now: now);
    expect(gaps, isEmpty);
  });

  test('accounts are checked separately', () {
    expect(
      findBalanceGaps([
        sms('a', 500, hour: 9, balance: 10000),
        sms('x', 999, hour: 10, account: '9999', balance: 5000),
        sms('b', 300, hour: 17, balance: 9700),
      ], now: now),
      isEmpty,
    );
  });

  test('more money than expected is not a missing amount', () {
    expect(
      findBalanceGaps([
        sms('a', 500, hour: 9, balance: 10000),
        sms('b', 300, hour: 17, balance: 9900),
      ], now: now),
      isEmpty,
    );
  });

  test('Ignore hides that gap; old gaps are not shown', () {
    final all = [
      sms('a', 500, hour: 9, balance: 10000),
      sms('b', 300, hour: 17, balance: 9580),
    ];
    final id = findBalanceGaps(all, now: now).single.id;
    expect(findBalanceGaps(all, now: now, dismissed: {id}), isEmpty);
    expect(
      findBalanceGaps(all, now: now.add(const Duration(days: 40))),
      isEmpty,
    );
  });

  group('only from when Savvo started watching', () {
    final all = [
      sms('a', 500, hour: 9, balance: 10000),
      sms('b', 300, hour: 12, balance: 9580), // ₹120 gap, 9:00 → 12:00
      sms('c', 100, hour: 17, balance: 9440), // ₹40 gap, 12:00 → 17:00
    ];

    test('gaps from before install (the first SMS import) are left out', () {
      final gaps = findBalanceGaps(
        all,
        now: now,
        watchingSince: day.add(const Duration(hours: 10)),
      );
      expect(gaps.single.amountPaise, 4000);
    });

    test('nothing yet when watching only just started', () {
      expect(findBalanceGaps(all, now: now, watchingSince: now), isEmpty);
    });
  });
}
