import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/data/repositories/transaction_repository.dart';
import 'package:savvo/data/transaction_store.dart';
import 'package:savvo/features/sms/sms_importer.dart';

void main() {
  late TransactionStore store;
  late SmsImporter importer;

  setUp(() async {
    store = TransactionStore(repository: InMemoryTransactionRepository());
    await store.load();
    importer = SmsImporter(store);
  });

  final t0 = DateTime(2026, 10, 14, 13, 10);
  final hdfc = SmsMessage(
    sender: 'JD-HDFCBK-S',
    body:
        'Sent Rs.232.00 From HDFC Bank A/C *4821 To KUMAR GENERAL STORE '
        'On 14/10/26 Ref 629100004321',
    received: t0,
  );

  test('imports payments, ignores the rest, counts banks', () async {
    final result = await importer.import([
      hdfc,
      SmsMessage(sender: 'VM-HDFCBK', body: 'Your OTP is 123456', received: t0),
      SmsMessage(
        sender: '+919812345678',
        body: 'hi, sent you Rs 500',
        received: t0,
      ),
    ]);
    expect(result.added.length, 1);
    expect(result.ignored, 2);
    expect(result.banks, {'HDFC Bank': 1});

    final t = store.transactions.single;
    expect(t.source, TransactionSource.sms);
    expect(t.bank, 'HDFC Bank');
    expect(t.reference, '629100004321');
    expect(t.rawSms, hdfc.body);
  });

  test('re-scanning the same SMS adds nothing', () async {
    await importer.import([hdfc]);
    final again = await importer.import([hdfc]);
    expect(again.added, isEmpty);
    expect(again.duplicates, 1);
    expect(store.transactions.length, 1);
  });

  test('same reference from two senders is one payment', () async {
    final result = await importer.import([
      hdfc,
      SmsMessage(
        sender: 'VM-PAYTMB',
        body:
            'Rs.232.00 sent to kumarstore@ybl from Paytm Payments Bank a/c '
            '91XX1234. UPI Ref:629100004321.',
        received: t0.add(const Duration(seconds: 20)),
      ),
    ]);
    expect(result.added.length, 1);
    expect(result.duplicates, 1);
  });

  test('same amount within 3 minutes without references merges', () async {
    SmsMessage card(Duration after) => SmsMessage(
      sender: 'CP-SBICRD',
      body:
          'Transaction of Rs.799.00 made on your SBI Credit Card ending 3456 '
          'at NETFLIX COM on 14/10/26.',
      received: t0.add(after),
    );
    final result = await importer.import([
      card(Duration.zero),
      card(const Duration(minutes: 1)),
      card(const Duration(minutes: 30)), // a genuine second charge
    ]);
    expect(result.added.length, 2);
    expect(result.duplicates, 1);
  });

  test('unsure payments are marked for review', () async {
    await importer.import([
      SmsMessage(
        sender: 'VM-SBIUPI',
        body:
            'Rs85.0 debited@SBI UPI frm A/cX7302 on 14Oct26 RefNo 627000005678.',
        received: t0,
      ),
    ]);
    expect(store.transactions.single.needsReview, isTrue);
  });

  test('own-account transfer: both legs kept, neither counted', () async {
    await importer.import([
      SmsMessage(
        sender: 'JD-HDFCBK-S',
        body:
            'Sent Rs.10000.00 From HDFC Bank A/C *4821 To VISHAL K On '
            '14/10/26 Ref 629100009999',
        received: t0,
      ),
      SmsMessage(
        sender: 'VM-SBIUPI',
        body:
            'Dear SBI UPI User, ur A/cX1234 credited by Rs10000 on 14Oct26 '
            'by (Ref no 629100009999)',
        received: t0.add(const Duration(seconds: 20)),
      ),
    ]);
    expect(store.transactions.length, 2);
    expect(store.transactions.every((t) => t.excluded), isTrue);
    expect(store.spentInMonth(t0), 0);
    expect(store.receivedInMonth(t0), 0);
  });

  test('a credit with a different reference is real income', () async {
    await importer.import([
      hdfc,
      SmsMessage(
        sender: 'VM-SBIUPI',
        body:
            'Dear SBI UPI User, ur A/cX1234 credited by Rs232 on 14Oct26 '
            'by (Ref no 629100001111)',
        received: t0.add(const Duration(minutes: 1)),
      ),
    ]);
    expect(store.transactions.where((t) => t.excluded), isEmpty);
    expect(store.receivedInMonth(t0), 23200);
  });

  test('the same SMS delivered twice, hours apart, is one payment', () async {
    final again = SmsMessage(
      sender: hdfc.sender,
      body: hdfc.body.replaceAll(' ', '  '),
      received: t0.add(const Duration(hours: 6)),
    );
    await importer.import([hdfc]);
    final result = await importer.import([again]);
    expect(result.added, isEmpty);
    expect(store.transactions.length, 1);
  });

  group('biller receipts and bank debits for the same bill', () {
    final vi = SmsMessage(
      sender: 'VM-VIAUTO',
      body:
          'SUCCESS: Your payment via Vi Auto Pay for Rs.532.18 was '
          'successful. Amount will be credited to your Vi account in 30 mins.',
      received: t0,
    );
    final bank = SmsMessage(
      sender: 'VM-HDFCBK',
      body:
          'Rs.532.18 debited from A/c XX4821 on 14-10-26 towards Vi AutoPay '
          'mandate. UPI Ref 512399990001',
      received: t0.add(const Duration(hours: 1)),
    );

    test('a receipt alone is money out (no bank SMS came)', () async {
      await importer.import([vi]);
      final t = store.transactions.single;
      expect(t.direction, Direction.debit);
      expect(t.payee, 'Vi');
      expect(store.spentInMonth(t0), 53218);
      expect(store.receivedInMonth(t0), 0);
    });

    test('the bank debit replaces an earlier receipt', () async {
      await importer.import([vi]);
      await importer.import([bank]);
      expect(store.transactions.single.rawSms, bank.body);
      expect(store.spentInMonth(t0), 53218);
    });

    test('a receipt after the bank debit is skipped', () async {
      await importer.import([bank]);
      await importer.import([vi]);
      expect(store.transactions.single.rawSms, bank.body);
    });

    test('both in one scan keep only the bank debit', () async {
      await importer.import([vi, bank]);
      expect(store.transactions.single.rawSms, bank.body);
    });
  });
}
