import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/features/sms/sms_parser.dart';

/// Banks that don't write "debited" or "Rs.": Canara, Union, Bank of Baroda,
/// South Indian Bank… The layouts are the banks'; every name, number and
/// amount is made up.
void main() {
  final received = DateTime(2026, 12, 30, 16);

  ParsedSms? parse(String sender, String body) =>
      SmsParser.parse(sender: sender, body: body, received: received);

  const canaraTea =
      'Dear Customer, Acct XXX123 Dr. INR 180.00 on 30/12/26 to KUMAR STORE; '
      'UPI: 111122223333; Bal INR 900.10.Not you?SMS BLOCKUPI to '
      '9000000000-CanaraBank';

  test('Canara: "Dr. INR" is a payment, with everything filled in', () {
    final p = parse('VM-CANBNK-S', canaraTea)!;
    expect(p.direction, Direction.debit);
    expect(p.amountPaise, 18000);
    expect(p.payee, 'Kumar Store');
    expect(p.bank, 'Canara Bank');
    expect(p.account, '123');
    expect(p.reference, '111122223333');
    expect(p.balancePaise, 90010);
    expect(p.date, received);
    expect(p.confident, isTrue);
  });

  group('payments other banks write their own way', () {
    for (final (sender, body, direction, paise, payee, balance) in [
      (
        'VM-CANBNK-S',
        'A/c XX123 Cr INR 2,500.00 on 30/12/26 from ANITA R; IMPS: '
            '111122223334; Bal INR 7,500.00-CanaraBank',
        Direction.credit,
        250000,
        'Anita R',
        750000,
      ),
      (
        'VM-CANBNK-S',
        'Dear Customer, Acct XX123 Dr. INR 80.00 on 30/12/2026 to M. K. '
            'STORES; UPI: 111122223335; Bal INR 820.10. Not you?-CanaraBank',
        Direction.debit,
        8000,
        'M. K. Stores',
        82010,
      ),
      (
        'VK-UNIONB-S',
        'A/c *1234 Debited for Rs:120.00 on 30-12-2026 16:00:00 by Mob Bk '
            'ref no 111122223336 Avl Bal Rs:900.00',
        Direction.debit,
        12000,
        'Payment',
        90000,
      ),
      (
        'VK-UNIONB-S',
        'Union Bank of India A/c*1234 Dr Rs166.00 on 30-12-26 16:00 by MB '
            '9100000001 KUMAR STORE, Bal Rs734.00 Not U?Call 9000000000',
        Direction.debit,
        16600,
        'Kumar Store',
        73400,
      ),
      (
        'VK-UNIONB-S',
        'Union Bank of India A/c*1234 Cr Rs500.00 on 30-12-26 16:00 by MB '
            '9100000002 ANITA R, Bal Rs1234.00',
        Direction.credit,
        50000,
        'Anita R',
        123400,
      ),
      (
        'VM-BOBSMS-S',
        'Rs.200.00 Dr. from A/C XXXXXX1234 and Cr. to kumarstore@fakebank. '
            'Ref:111122223337. AvlBal:Rs5000.00(2026:12:30 16:00:00)-BOB',
        Direction.debit,
        20000,
        'Kumarstore',
        500000,
      ),
      (
        'VM-SIBSMS-S',
        'UPI debit:Rs.599.00 A/c X1234, 30-12-26 16:00:00 RRN: 111122223338 '
            'Bal:Rs.2345.00 Block A/c?-South Indian Bank',
        Direction.debit,
        59900,
        'UPI payment',
        234500,
      ),
      (
        'VM-SIBSMS-S',
        'UPI Credit:INR Rs.1500.00 in A/c X1234. Info: UPI/FAKE/111122223339/ '
            'Anita R on 30-12-26 16:00:00.Final balance is Rs.3845.00',
        Direction.credit,
        150000,
        'UPI received',
        384500,
      ),
      (
        'VM-KBLBNK-S',
        'Your Account x001234x has been DEBITED for Rs.368/-',
        Direction.debit,
        36800,
        'Payment',
        null,
      ),
      (
        'AD-FEDBNK-S',
        'Hi,Rs.1100credited in your A/c XX1234 on 30DEC2026 16:00:00 using '
            'cash deposit machine. Current Bal: Rs.1181.90 - Federal Bank',
        Direction.credit,
        110000,
        'Cash deposit',
        118190,
      ),
    ]) {
      test(body, () {
        final p = parse(sender, body);
        expect(p, isNotNull);
        expect(p!.direction, direction);
        expect(p.amountPaise, paise);
        expect(p.payee, payee);
        expect(p.balancePaise, balance);
        expect(p.bank, isNotNull);
      });
    }
  });

  group('read right, not just read', () {
    test('fifty paise, not the balance after it', () {
      for (final body in [
        'Your UCO Bank A/c XX1234 has been Debited with Rs..50 by '
            'Transfer.Avl Bal in your A/c is Rs.2,992.54.',
        'Rs..50 debited from A/c XX1234 by Transfer. Avl Bal Rs.2,992.54',
      ]) {
        final p = parse('AD-UCOBNK-S', body)!;
        expect(p.amountPaise, 50, reason: body);
        expect(p.balancePaise, 299254, reason: body);
      }
    });

    test('a charge is not the balance when the balance is missing', () {
      final p = parse(
        'AD-UCOBNK-S',
        'A/c XX1234 Debited with Rs.200.00 on 30-12-2026 by UCO-UPI.Avl Bal '
            'unavailable. Service charge Rs.10.00',
      )!;
      expect(p.amountPaise, 20000);
      expect(p.balancePaise, isNull);
    });

    test('money someone received from the user went out', () {
      final p = parse(
        'AD-FEDBNK-S',
        'Anita R has received Rs 600.000 from your A/c XX1234 via NEFT on '
            '30-12-2026 16:00:04. Ref no. FAKE1111222233 - Federal Bank',
      )!;
      expect(p.direction, Direction.debit);
      expect(p.amountPaise, 60000);
    });

    test('the last digits of a long account number', () {
      expect(SmsParser.accountIn('Ac XXXXXXXX00341234 Debited'), '1234');
    });

    for (final (body, payee) in [
      (
        'Sent Rs.440.00 from A/c *1234 on 30-12-26 to KUMAR FOODS.RRN '
            '111122223340.Avl Bal Rs.4585.65.Not you?',
        'Kumar Foods',
      ),
      (
        'IDBI Bank Acct XX1234 debited for Rs 40.00 on 30-Dec-26; Bal Rs '
            '1000.00 KUMAR STORE credited. UPI:111122223341.',
        'Kumar Store',
      ),
      (
        'A/c X1234 credited INR 125.00 From Kumar Store/UPI:111122223342. '
            'Bal INR 9000.00-PNB',
        'Kumar Store',
      ),
      (
        'Your a/c no XX1234 is credited by Rs 125.00 on 30-12-2026 (IMPS Ref '
            'no 111122223343)-PNB',
        'Bank transfer received',
      ),
      (
        'Hi, payment of INR 199.00 for Netflix via e-mandate ID: FAKE123 on '
            'Federal Bank Debit Card 1234 is processed successfully. To '
            'manage, visit: https://example.com',
        'Netflix',
      ),
      (
        'Sent Rs.500.00 From HDFC Bank A/C *1234 To DR. ANITA CLINIC On '
            '30/12/26 Ref 111122223344 Not You? Call 1800',
        'Dr. Anita Clinic',
      ),
    ]) {
      test('named $payee: $body', () {
        expect(parse('AD-FEDBNK-S', body)!.payee, payee);
      });
    }
  });

  group('still not payments', () {
    for (final body in [
      '123456 is your OTP for a Dr. INR 500.00 transaction on your card.',
      'Get Cr INR 500.00 cashback on your first UPI payment. T&C apply.',
      'Your appointment with Dr. Rs Kumar is on 30/12/26. Fee INR 500',
      'Reminder: scheduled IMPS Cr INR 500.00 to A/c XX123 is due on 30/12/26',
      'Payment of INR 1500.0 received for CanaraBank CreditCard 4321 on '
          '30-12-2026. Avl limit: INR 50000.0',
      'Payment of Rs 1317.80 received for your BOBCARD ending 2844.',
      'Dear Customer, auto pay facility has been successfully activated on '
          'your Card XX1234 for Rs. 75000.00, from Fake Cloud.',
    ]) {
      test(body, () => expect(parse('VM-CANBNK-S', body), isNull));
    }

    test('"27,000.00 CR" is a balance, not money in', () {
      final p = parse(
        'AD-INDBNK-S',
        'Sent Rs.440.00 from A/c *1234 on 30-12-26 to KUMAR. Avl Bal '
            'Rs.27000.00 CR',
      )!;
      expect(p.direction, Direction.debit);
    });
  });
}
