import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/data/repositories/transaction_repository.dart';
import 'package:savvo/data/transaction_store.dart';
import 'package:savvo/features/sms/sms_repair.dart';

/// Payments saved by older parser versions, with made-up SMS.
void main() {
  final at = DateTime(2026, 10, 14, 18, 30);

  Transaction old(
    String id,
    String payee,
    String sms, {
    Direction direction = Direction.debit,
    int paise = 200000,
    Category category = Category.other,
  }) => Transaction(
    id: id,
    amountPaise: paise,
    payee: payee,
    category: category,
    date: at,
    direction: direction,
    source: TransactionSource.sms,
    rawSms: sms,
  );

  test('fixes withdrawals, flipped credits and card bill receipts', () async {
    final store = TransactionStore(
      repository: InMemoryTransactionRepository([
        old(
          'atm',
          'Icici Bank Atm Mg Road Bangalore',
          'Acct XX123 debited with INR 2,000.00 on 12-Oct-26 at ICICI BANK '
              'ATM MG ROAD BANGALORE. Avl Bal INR 10,000.00',
        ),
        old(
          'in',
          'UPI payment',
          'Amit K has sent you Rs.2000.00 to your Kotak Bank a/c X1234 on '
              '12-10-26. UPI Ref 512345678901',
        ),
        old(
          'card',
          'Money received',
          'Thank you for your payment of Rs.2,000.00 towards your SBI Credit '
              'Card XX1234.',
          direction: Direction.credit,
          category: Category.income,
        ),
      ]),
      clock: () => at,
    );
    await store.load();

    expect(await repairSmsPayments(store), 3);
    expect(store.byId('card'), isNull, reason: 'a card receipt is no payment');

    final atm = store.byId('atm')!;
    expect(atm.payee, 'Cash withdrawal');
    expect(atm.category, Category.cash);

    final received = store.byId('in')!;
    expect(received.direction, Direction.credit);
    expect(received.excluded, isFalse);

    expect(store.spentInMonth(), 200000);
    expect(store.receivedInMonth(), 200000);

    // Running it again changes nothing.
    expect(await repairSmsPayments(store), 0);
  });

  test('turns biller receipts into money out and drops copies', () async {
    const vi =
        'Your payment of Rs.399.00 for Vi postpaid number 98XXXXXX10 has been '
        'successfully credited to Vi Payments. Ref 123456.';
    const debit =
        'Rs 120.00 debited from A/c XX1234 to VPA chai@okaxis on 13-10-26. '
        'UPI Ref 512300001111';
    final store = TransactionStore(
      repository: InMemoryTransactionRepository([
        old(
          'vi1',
          'Vi Payments',
          vi,
          direction: Direction.credit,
          paise: 39900,
        ),
        old(
          'vi2',
          'Vi Payments',
          vi,
          direction: Direction.credit,
          paise: 39900,
        ),
        old('d1', 'Chai', debit, paise: 12000),
        Transaction(
          id: 'd2',
          amountPaise: 12000,
          payee: 'Chai',
          category: Category.other,
          date: at.add(const Duration(hours: 5)),
          source: TransactionSource.sms,
          rawSms: '$debit ',
        ),
      ]),
      clock: () => at,
    );
    await store.load();
    await repairSmsPayments(store);
    // One Vi receipt (the copy is gone), now money out, plus the debit.
    final kept = store.transactions.where((t) => t.id.startsWith('vi'));
    expect(kept.length, 1);
    expect(kept.single.direction, Direction.debit);
    expect(store.byId('d1'), isNotNull);
    expect(store.receivedInMonth(), 0);
    expect(store.spentInMonth(), 39900 + 12000);
  });

  test('a saved Vi AutoPay receipt becomes money out', () async {
    final store = TransactionStore(
      repository: InMemoryTransactionRepository([
        old(
          'vi',
          'Money received',
          'SUCCESS: Your payment via Vi Auto Pay for Rs.532.18 was successful. '
              'Amount will be credited to your Vi account in 30 mins. Track '
              'your past payments on Vi app',
          direction: Direction.credit,
          paise: 53218,
          category: Category.income,
        ),
      ]),
      clock: () => at,
    );
    await store.load();
    await repairSmsPayments(store);
    final t = store.transactions.single;
    expect(t.direction, Direction.debit);
    expect(t.payee, 'Vi');
    expect(t.category, Category.bills);
  });

  test('backfills the account and balance on older SMS payments', () async {
    final store = TransactionStore(
      repository: InMemoryTransactionRepository([
        old(
          'a',
          'Raju',
          'Rs.450.00 debited from A/c XX1234 on 14-10-26 to VPA '
              'raju@okaxis. Avl Bal Rs.12,340.50',
        ),
        Transaction(
          id: 'm',
          amountPaise: 2000,
          payee: 'Chai',
          category: Category.food,
          date: at,
        ),
      ]),
    );
    await store.load();
    expect(await backfillSmsAccounts(store), 1);
    final t = store.byId('a')!;
    expect(t.account, '1234');
    expect(t.balancePaise, 1234050);
    expect(await backfillSmsAccounts(store), 0);
  });
}
