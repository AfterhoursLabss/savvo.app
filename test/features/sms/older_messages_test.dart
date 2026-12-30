import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/features/sms/sms_importer.dart';
import 'package:savvo/features/sms/sms_repair.dart';

import '../../helpers.dart';

/// What happens to older messages when Savvo learns to read more of them:
/// the inbox is read once more and saved payments are put right. Every name,
/// number and amount is made up.
void main() {
  final received = DateTime(2026, 12, 30, 16);

  const canaraTea =
      'Dear Customer, Acct XXX123 Dr. INR 180.00 on 30/12/26 to KUMAR STORE; '
      'UPI: 111122223333; Bal INR 900.10.Not you?SMS BLOCKUPI to '
      '9000000000-CanaraBank';

  group('reading older messages', () {
    SmsMessage sms(DateTime at, {String body = canaraTea}) =>
        SmsMessage(sender: 'VM-CANBNK-S', body: body, received: at);
    Transaction typed(DateTime at, {int paise = 18000}) => Transaction(
      id: 'typed-${at.millisecondsSinceEpoch}',
      amountPaise: paise,
      payee: 'Tea with Anu',
      category: Category.food,
      date: at,
      note: 'my treat',
    );

    test('one the user typed that day stays one, with their words', () async {
      final s = await makeStores(
        transactions: [typed(DateTime(2026, 12, 30, 9))],
      );
      final importer = SmsImporter(s.store);
      final result = await importer.import([sms(received)], older: true);
      final t = s.store.transactions.single;
      expect(result.added, isEmpty);
      expect(result.matchedTyped, 1);
      expect(result.merged, 0);
      expect(
        (t.payee, t.category, t.note),
        ('Tea with Anu', Category.food, 'my treat'),
      );
      expect((t.source, t.bank), (TransactionSource.sms, 'Canara Bank'));
      expect(t.balancePaise, 90010);

      // Reading it again changes nothing.
      await importer.import([sms(received)], older: true);
      expect(s.store.transactions, hasLength(1));
    });

    test('another day or another amount is another payment', () async {
      for (final other in [
        typed(DateTime(2026, 12, 29, 16)),
        typed(DateTime(2026, 12, 30, 9), paise: 18100),
      ]) {
        final s = await makeStores(transactions: [other]);
        await SmsImporter(s.store).import([sms(received)], older: true);
        expect(s.store.transactions, hasLength(2));
      }
    });

    test('a new message never swallows a typed payment', () async {
      final s = await makeStores(
        transactions: [typed(DateTime(2026, 12, 30, 9))],
      );
      await SmsImporter(s.store).import([sms(received)]);
      expect(s.store.transactions, hasLength(2));
    });

    test('after an update, dropped messages come back by themselves', () async {
      final s = await makeStores();
      await s.settings.setSmsEnabled(true);
      await s.smsSource.requestPermission();
      final at = DateTime.now().subtract(const Duration(days: 40));
      s.smsSource.inbox.add(sms(at));
      await s.settings.setLastSmsScan(DateTime.now());
      await s.sms.syncNow();
      expect(s.store.transactions, isEmpty, reason: 'only new ones are read');

      await s.settings.clearLastSmsScan();
      await s.sms.syncNow();
      expect(s.store.transactions.single.amountPaise, 18000);
      expect(s.settings.lastSmsScan, isNotNull);
    });
  });

  test('saved payments are put right, and good ones left alone', () async {
    Transaction saved(
      String id,
      String raw, {
      required int paise,
      required String payee,
      String? account,
      Direction direction = Direction.debit,
      String bank = 'PNB',
    }) => Transaction(
      id: id,
      amountPaise: paise,
      payee: payee,
      category: Category.shopping,
      date: received,
      direction: direction,
      source: TransactionSource.sms,
      rawSms: raw,
      bank: bank,
      account: account,
    );
    final s = await makeStores(
      transactions: [
        saved(
          'autopay',
          'Dear Customer, auto pay facility has been successfully activated '
              'on your Card XX1234 for Rs. 75000.00, from Fake Cloud.',
          paise: 7500000,
          payee: 'Payment',
        ),
        saved(
          'paise',
          'Your UCO Bank A/c XX1234 has been Debited with Rs..50 by '
              'Transfer.Avl Bal in your A/c is Rs.2,992.54.',
          paise: 299254,
          payee: 'Payment',
          account: '1234',
          bank: 'UCO Bank',
        ),
        saved(
          'name',
          'Sent Rs.440.00 from A/c *1234 on 30-12-26 to KUMAR FOODS.RRN '
              '111122223340.Avl Bal Rs.4585.65.',
          paise: 44000,
          payee: 'KUMAR FOODS.RRN 111122223340.Avl',
          account: '1234',
          bank: 'Indian Bank',
        ),
        // No account in the text: only the bank's name says it's a payment.
        saved(
          'federal',
          'Rs 150.00 debited via UPI on 30-12-2026 16:00:25 to VPA '
              'kumar.store@fakebank.Ref No 111122223345.-Federal Bank',
          paise: 15000,
          payee: 'The Corner Shop',
          bank: 'Federal Bank',
        ),
      ],
    );
    await repairSmsPayments(s.store);
    expect(s.store.byId('autopay'), isNull);
    expect(s.store.byId('paise')!.amountPaise, 50);
    expect(s.store.byId('name')!.payee, 'Kumar Foods');
    expect(s.store.byId('federal')!.payee, 'The Corner Shop');
    expect(s.store.byId('federal')!.category, Category.shopping);
    expect(await repairSmsPayments(s.store), 0);
  });
}
