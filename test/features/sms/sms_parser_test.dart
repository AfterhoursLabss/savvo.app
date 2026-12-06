import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/features/sms/sms_parser.dart';

/// Bank SMS formats collected from public sources (txnparse rules and
/// issue reports, community format lists). Every number, name and account
/// below is made up.
void main() {
  final received = DateTime(2026, 10, 14, 18, 30);

  ParsedSms? parse(String sender, String body, {DateTime? at}) =>
      SmsParser.parse(sender: sender, body: body, received: at ?? received);

  void expectTxn(
    String sender,
    String body, {
    required int paise,
    required Direction direction,
    required String payee,
    String? ref,
    String? account,
    DateTime? date,
    PaymentChannel? channel,
    Category? category,
    String? bank,
  }) {
    final p = parse(sender, body);
    expect(p, isNotNull, reason: body);
    expect(p!.amountPaise, paise, reason: 'amount: $body');
    expect(p.direction, direction, reason: 'direction: $body');
    expect(p.payee, payee, reason: 'payee: $body');
    if (ref != null) expect(p.reference, ref, reason: 'ref: $body');
    if (account != null) expect(p.account, account, reason: 'acct: $body');
    if (date != null) expect(p.date, date, reason: 'date: $body');
    if (channel != null) expect(p.channel, channel, reason: 'channel: $body');
    if (category != null) expect(p.category, category, reason: 'cat: $body');
    if (bank != null) expect(p.bank, bank, reason: 'bank: $body');
  }

  group('HDFC', () {
    test('UPI sent (multi-line)', () {
      expectTxn(
        'JD-HDFCBK-S',
        'Sent Rs.232.00\nFrom HDFC Bank A/C *4821\nTo KUMAR GENERAL STORE\n'
            'On 14/10/26\nRef 629100004321\nNot You?\n'
            'Call 18002586161/SMS BLOCK UPI to 7308080808',
        paise: 23200,
        direction: Direction.debit,
        payee: 'Kumar General Store',
        ref: '629100004321',
        date: received, // same day → arrival time
        category: Category.groceries,
        bank: 'HDFC Bank',
      );
    });

    test('UPI credit from VPA', () {
      expectTxn(
        'AD-HDFCBK-S',
        'Credit Alert!\nRs.3500.00 credited to HDFC Bank A/c XX4821 on 13-10-26 '
            'from VPA amit.k@okicici (UPI 629187650000)',
        paise: 350000,
        direction: Direction.credit,
        payee: 'Amit K',
        ref: '629187650000',
        account: '4821',
        date: DateTime(2026, 10, 13, 12),
        channel: PaymentChannel.upi,
      );
    });

    test('NEFT deducted', () {
      expectTxn(
        'VM-HDFCBK',
        'Amt Deducted! Rs.11500 from your HDFC Bank A/c XX4821 for NEFT txn via '
            'HDFC Bank Online Banking Not you?Call 18002586161/SMS BLOCK OB to 7308080808',
        paise: 1150000,
        direction: Direction.debit,
        payee: 'Bank transfer',
        channel: PaymentChannel.neft,
      );
    });

    test('debit mandate', () {
      expectTxn(
        'VM-HDFCBK',
        'Debit Alert! Your HDFC Bank A/c xx4821 has been debited Rs 1117 on '
            "06th Oct' 2026 via Debit Mandate for RAZORPAY_SOFTWARE_PVT",
        paise: 111700,
        direction: Direction.debit,
        payee: 'Razorpay Software Pvt',
        date: DateTime(2026, 10, 6, 12),
        channel: PaymentChannel.mandate,
      );
    });

    test('card spend', () {
      expectTxn(
        'JD-HDFCBK',
        'Spent Rs.1,499.00 On HDFC Bank Card 5678 At AMAZON PAY INDIA On '
            '2026-10-13:17:58:06 Not You? To Block+Reissue Call 18002586161',
        paise: 149900,
        direction: Direction.debit,
        payee: 'Amazon Pay India',
        account: '5678',
        category: Category.shopping,
        date: DateTime(2026, 10, 13, 12),
      );
    });
  });

  group('SBI', () {
    test('UPI user debit', () {
      expectTxn(
        'AX-SBIUPI-S',
        'Dear UPI user A/C X7302 debited by 5.00 on date 11Oct26 trf to MEENA R K '
            'Refno 244640011111. If not u? call-1800111109.',
        paise: 500,
        direction: Direction.debit,
        payee: 'Meena R K',
        ref: '244640011111',
        account: '7302',
        date: DateTime(2026, 10, 11, 12),
        bank: 'SBI',
      );
    });

    test('SBI user transfer to', () {
      expectTxn(
        'VM-SBIUPI',
        'Dear SBI User, your A/c X7302-debited by Rs640.0 on 29Sep26 transfer to '
            'RELIANCE RETAIL Ref No 627200001234. If not done by u, fwd this SMS to '
            '9223008333/Call 1800111109 or 09449112211 to block UPI -SBI',
        paise: 64000,
        direction: Direction.debit,
        payee: 'Reliance Retail',
        ref: '627200001234',
        category: Category.groceries,
      );
    });

    test('short UPI debit has no payee → fallback, needs review', () {
      final p = parse(
        'VM-SBIUPI',
        'Rs85.0 debited@SBI UPI frm A/cX7302 on 27Sep26 RefNo 627000005678. '
            'If not done by u, fwd this SMS to 9223008333',
      )!;
      expect(p.amountPaise, 8500);
      expect(p.payee, 'UPI payment');
      expect(p.confident, isFalse);
      expect(p.reference, '627000005678');
    });

    test('UPI credit transfer from', () {
      expectTxn(
        'AD-SBIUPI',
        'Your a/c no. XXXXXXXX7302 is credited by Rs.1,250.00 on 13Oct26 transfer '
            'from SUNIL MEHTA Ref No 629800009876 -SBI',
        paise: 125000,
        direction: Direction.credit,
        payee: 'Sunil Mehta',
        ref: '629800009876',
      );
    });

    test('IMPS debit with both legs is a debit', () {
      expectTxn(
        'SBIINB',
        'Dear Customer, Your a/c no. XXXXXXXX7302 is debited for Rs.2,000.00 on '
            '14-10-26 and a/c XXXXXXX4410 credited (IMPS Ref no 628700001111).If not '
            'done by you, call 1800111109 -SBI',
        paise: 200000,
        direction: Direction.debit,
        payee: 'Bank transfer',
        ref: '628700001111',
        account: '7302',
        channel: PaymentChannel.imps,
      );
    });

    test('IMPS credit from mobile-linked account', () {
      expectTxn(
        'SBIINB',
        'Dear Customer, Your a/c no. XXXXXXXX7302 is credited by Rs.7,500.00 on '
            '12-10-26 by a/c linked to mobile 9XXXXXX123-KOTAK BANK (IMPS Ref no '
            '629100002222).',
        paise: 750000,
        direction: Direction.credit,
        payee: 'Kotak Bank',
        ref: '629100002222',
      );
    });

    test('CBS debit ignores Avl Bal', () {
      expectTxn(
        'CBSSBI',
        'Dear Customer, Your A/C XXXXX347302 has a debit by transfer of '
            'Rs 2,000.00 on 13/10/26. Avl Bal Rs 18,250.50.-SBI',
        paise: 200000,
        direction: Direction.debit,
        payee: 'Payment',
        account: '7302',
      );
    });

    test('service charge', () {
      expectTxn(
        'CBSSBI',
        'Your AC XXXXX347302 Debited INR 118.00 on 13/10/26 -Service Charge for '
            'forex trans. Avl Bal INR 18,442.50.-SBI',
        paise: 11800,
        direction: Direction.debit,
        payee: 'Service Charge for forex trans',
      );
    });

    test('deposit by transfer', () {
      expectTxn(
        'CBSSBI',
        'Your A/C XXXXX347302 Credited INR 25,000.00 on 12/10/26 -Deposit by '
            'transfer from NEHA JOSHI. Avl Bal INR 43,442.50-SBI',
        paise: 2500000,
        direction: Direction.credit,
        payee: 'Neha Joshi',
      );
    });
  });

  group('ICICI', () {
    test('debit; payee credited', () {
      expectTxn(
        'VK-ICICIB',
        'ICICI Bank Acct XX123 debited for Rs 349.00 on 08-Oct-26; NETFLIX '
            'credited. UPI:401234567892. Call 18002662 for dispute.',
        paise: 34900,
        direction: Direction.debit,
        payee: 'Netflix',
        ref: '401234567892',
        category: Category.bills,
        date: DateTime(2026, 10, 8, 12),
      );
    });

    test('credit from payroll', () {
      expectTxn(
        'AX-ICICIB',
        'Dear Customer, Acct XX123 is credited with Rs 12,000.00 on 09-Oct-26 from '
            'ACME PAYROLL. UPI:401234567893-ICICI Bank.',
        paise: 1200000,
        direction: Direction.credit,
        payee: 'Acme Payroll',
      );
    });

    test('card spend ignores Avl Limit', () {
      expectTxn(
        'ICICIT',
        'INR 2,150.00 spent using ICICI Bank Card XX9012 on 10-OCT-26 on '
            'BIGBASKET. Avl Limit: INR 47,850.00. If not you, call 18002662.',
        paise: 215000,
        direction: Direction.debit,
        payee: 'Bigbasket',
        account: '9012',
        category: Category.groceries,
      );
    });

    test('card refund is a credit', () {
      expectTxn(
        'ICICIT',
        'Dear Customer, refund of INR 799.00 from Myntra has been credited to your '
            'ICICI Bank Credit Card XX1234 on 12-OCT-26.',
        paise: 79900,
        direction: Direction.credit,
        payee: 'Myntra',
      );
    });
  });

  group('Axis', () {
    test('UPI P2M debit (multi-line)', () {
      expectTxn(
        'AX-AXISBK-S',
        'INR 3732.00 debited\nA/c no. XX5555\n14-10-26, 13:52:41\n'
            'UPI/P2M/629412345678/Sri Kauvery Medical\n'
            'Not you? SMS BLOCKUPI Cust ID to 919951860002\nAxis Bank',
        paise: 373200,
        direction: Direction.debit,
        payee: 'Sri Kauvery Medical',
        ref: '629412345678',
        account: '5555',
        category: Category.health,
        bank: 'Axis Bank',
      );
    });

    test('NEFT credit with Info-', () {
      expectTxn(
        'AXISBK',
        'INR 15,000.00 credited to A/c no. XX5555 on 12-10-26 at 10:02:33 IST. '
            'Info- NEFT/ACME CORP. Avl Bal- INR 42,310.75 - Axis Bank',
        paise: 1500000,
        direction: Direction.credit,
        payee: 'Acme Corp',
      );
    });
  });

  group('cards and payments banks', () {
    test('SBI Card', () {
      expectTxn(
        'CP-SBICRD',
        'Transaction of Rs.799.00 made on your SBI Credit Card ending 3456 at '
            'NETFLIX COM on 10/10/26. If not done by you, report at sbicard.com',
        paise: 79900,
        direction: Direction.debit,
        payee: 'Netflix Com',
        account: '3456',
        bank: 'SBI Card',
      );
    });

    test('Paytm UPI sent to VPA', () {
      expectTxn(
        'VM-PAYTMB',
        'Rs.250.00 sent to swiggy.in@axisbank from Paytm Payments Bank a/c 91XX1234. '
            'UPI Ref:629111112222.',
        paise: 25000,
        direction: Direction.debit,
        payee: 'Swiggy',
        ref: '629111112222',
        category: Category.food,
        bank: 'Paytm Payments Bank',
      );
    });

    test('Paytm ATM withdrawal', () {
      expectTxn(
        'VM-PAYTMB',
        'Rs.2000.00 withdrawn at SBI ATM ANDHERI on 12-10-2026 using Debit Card. '
            'Avl Bal:Rs.5400. RefNo. 629133334444. :PPBL',
        paise: 200000,
        direction: Direction.debit,
        payee: 'Cash withdrawal',
        channel: PaymentChannel.atm,
      );
    });

    test('generic UPI debit to VPA', () {
      expectTxn(
        'BX-KOTAKB',
        'Rs 150.00 debited from account ending 1234 to 9876543210@ybl on '
            '12-10-26. UPI Ref: 432198765123',
        paise: 15000,
        direction: Direction.debit,
        payee: 'UPI payment',
        ref: '432198765123',
        bank: 'Kotak Bank',
      );
    });
  });

  group('ignored messages', () {
    final ignored = {
      'OTP': 'Your OTP for txn of Rs.500.00 at AMAZON is 123456. Do not share.',
      'failed':
          'Your UPI transfer of Rs 2,000.00 to Ravi M on 12-Oct-26 failed. Ref 629283718192.',
      'declined':
          'Txn of Rs.999 on HDFC Bank Card 5678 declined due to insufficient balance.',
      'future':
          'Rs.499 will be debited from your A/c XX4821 on 15-10-26 towards NETFLIX mandate.',
      'card bill payment':
          'Dear Customer, Payment of INR 12,000.00 has been received towards your ICICI Bank Credit Card XX1234 on 29-SEP-26 through UPI.',
      'bill due':
          'Total amount of Rs 12,345.00 or Minimum amount of Rs 600 is due by 30-OCT-26.',
      'collect request':
          'Rahul has requested money Rs 300 from you on Paytm. Pay or decline in app.',
      'promo': 'Get up to Rs 5,00,000 pre-approved loan. Apply now!',
    };
    for (final e in ignored.entries) {
      test(e.key, () => expect(parse('VM-HDFCBK', e.value), isNull));
    }

    test('messages from phone numbers are ignored (often scams)', () {
      expect(
        parse(
          '+919812345678',
          'Rs.5000 credited to your A/c XX1234. Click link to claim',
        ),
        isNull,
      );
    });

    test('plain chat with no amount', () {
      expect(parse('VM-HDFCBK', 'Thank you for banking with us.'), isNull);
    });
  });

  group('credited or debited', () {
    test('"has sent you" is money in', () {
      expectTxn(
        'JD-KOTAKB',
        'Amit K has sent you Rs.750.00 to your Kotak Bank a/c X1234 on '
            '12-10-26. UPI Ref 512345678901',
        paise: 75000,
        direction: Direction.credit,
        payee: 'UPI received',
      );
    });

    test('"transaction of … credited" is money in', () {
      final p = parse(
        'AD-IDFCFB',
        'A transaction of INR 1,200.00 has been credited to your A/C XX1234 '
            'on 12-10-26 from VPA amit.k@okaxis. Ref 512345678902',
      );
      expect(p!.direction, Direction.credit);
      expect(p.payee, 'Amit K');
    });

    test('a reversed debit is money in', () {
      final p = parse(
        'VM-HDFCBK',
        'Rs 499.00 debited on 10-10-26 for UPI txn has been reversed to your '
            'A/c XX1234. Ref 512345678903',
      );
      expect(p!.direction, Direction.credit);
    });

    test('Axis UPI P2A credit keeps the sender name', () {
      expectTxn(
        'AX-AXISBK',
        'INR 2,000.00 credited A/c no. XX1234 12-10-26, 10:12:01 '
            'UPI/P2A/512345678904/AMIT KUMAR Not you? SMS BLOCKUPI to 919951860002',
        paise: 200000,
        direction: Direction.credit,
        payee: 'Amit Kumar',
      );
    });

    test('debit to a person is still a debit', () {
      expectTxn(
        'VM-HDFCBK',
        'Sent Rs.300.00 From HDFC Bank A/C *1234 To RAVI SHARMA On 12/10/26 '
            'Ref 512345678905 Not You? Call 18002586161',
        paise: 30000,
        direction: Direction.debit,
        payee: 'Ravi Sharma',
      );
    });
  });

  group('cash', () {
    for (final body in [
      'Acct XX123 debited with INR 5,000.00 on 12-Oct-26 at ICICI BANK ATM '
          'MG ROAD BANGALORE. Avl Bal INR 10,000.00',
      'Your A/c XX1234 is debited by Rs.2000.00 on 12Oct26 ATM WDL '
          'S1ANWX01 KORAMANGALA. -SBI',
      'Rs 1000 debited from A/c XX1234 on 12-10-26 NFS*CASH WDL*12-10-26 '
          'Indiranagar BLR. Avl Bal Rs 900',
      'INR 3,000 withdrawn from your a/c XX1234 using AEPS at Ramesh '
          'Kirana, Ward 4 Main Road on 12-10-26',
    ]) {
      test('withdrawal shows as Cash withdrawal: $body', () {
        expectTxn(
          'VM-ICICIB',
          body,
          paise: parse('VM-ICICIB', body)!.amountPaise,
          direction: Direction.debit,
          payee: 'Cash withdrawal',
          channel: PaymentChannel.atm,
          category: Category.cash,
        );
      });
    }

    test('ATM card purchase is not a withdrawal', () {
      final p = parse(
        'VM-HDFCBK',
        'Rs 640.00 spent on your ATM cum debit card XX1234 at DMART on '
            '12-10-26. Avl Bal Rs 9000',
      );
      expect(p!.channel, isNot(PaymentChannel.atm));
      expect(p.payee, 'Dmart');
    });

    test('cash deposit is money in', () {
      expectTxn(
        'VM-SBIINB',
        'Your A/c XX1234 is credited by Rs.5,000.00 on 12-10-26 by cash '
            'deposit at CDM KORAMANGALA. -SBI',
        paise: 500000,
        direction: Direction.credit,
        payee: 'Cash deposit',
        channel: PaymentChannel.cashDeposit,
      );
    });
  });

  group('credit card bill payments are ignored (bank debit already counted)', () {
    for (final body in [
      'Thank you for your payment of Rs.12,500.00 towards your SBI Credit Card '
          'XX1234.',
      'Payment of INR 8,000 has been received on your ICICI Bank Credit Card '
          'XX1234 on 12-10-26.',
      'We have received payment of Rs 5,000.00 towards your HDFC Bank Credit '
          'Card ending 1234.',
    ]) {
      test(body, () => expect(parse('VM-SBICRD', body), isNull));
    }
  });

  group("billers' own receipts are money out, never in", () {
    for (final (sender, body, paise, payee) in [
      (
        'VM-VIAUTO',
        'SUCCESS: Your payment via Vi Auto Pay for Rs.532.18 was successful. '
            'Amount will be credited to your Vi account in 30 mins. Track your '
            'past payments on Vi app',
        53218,
        'Vi',
      ),
      (
        'AD-AIRTEL',
        'Your payment of Rs 299 for Airtel mobile 98XXXXXX10 is successful. '
            'It will be updated in your Airtel account shortly.',
        29900,
        'Airtel',
      ),
      (
        'JM-JIOPAY',
        'Your recharge of Rs.349 for Jio number 70XXXXXX21 was successful.',
        34900,
        'Jio',
      ),
    ]) {
      test(body, () {
        final p = parse(sender, body)!;
        expect(p.direction, Direction.debit);
        expect(p.amountPaise, paise);
        expect(p.payee, payee);
        expect(p.category, Category.bills);
        expect(p.fromBiller, isTrue);
      });
    }

    test('a bank debit for the same bill still counts', () {
      final p = parse(
        'VM-HDFCBK',
        'Rs.532.18 debited from A/c XX4821 on 30-11-26 towards Vi AutoPay '
            'mandate. UPI Ref 512399990001',
      );
      expect(p!.direction, Direction.debit);
      expect(p.amountPaise, 53218);
    });
  });

  group('balance after the payment', () {
    int? balance(String body) => parse('VM-HDFCBK-S', body)?.balancePaise;

    test('Avl Bal with currency', () {
      expect(
        balance(
          'Rs.450.00 debited from A/c XX1234 on 14-10-26 to VPA '
          'raju.tea@okaxis. Avl Bal Rs.12,340.50',
        ),
        1234050,
      );
    });

    test('Available balance is INR', () {
      expect(
        balance(
          'INR 2,000.00 credited to your A/c XX1234 on 14-10-26. '
          'Available balance is INR 5,000.00',
        ),
        500000,
      );
    });

    test('Bal: without a currency', () {
      expect(
        balance(
          'Rs 120 debited from a/c **1234 UPI Ref 612345678901. Bal:880.00',
        ),
        88000,
      );
    });

    test('the amount is never taken as the balance, nor a card limit', () {
      final p = parse(
        'AX-SBICRD-S',
        'Rs.799 spent on SBI Card ending 4821 at NETFLIX on 14/10/26. '
            'Avl Lmt Rs.45,000',
      );
      expect(p!.amountPaise, 79900);
      expect(p.balancePaise, isNull);
    });

    test('no balance in the SMS', () {
      expect(
        balance('Sent Rs.232.00 From HDFC Bank A/C *4821 To RAJU On 14/10/26'),
        isNull,
      );
    });

    test('account written as ••1234', () {
      expect(SmsParser.accountIn('Paid from HDFC Bank ••1234'), '1234');
      expect(SmsParser.accountIn('A/c XX5678 debited'), '5678');
    });
  });
}
