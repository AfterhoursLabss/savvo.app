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

  group('payments that never say "debited" or "spent"', () {
    for (final (sender, body, direction, paise, payee, account) in [
      (
        'AX-AXISBK-S',
        'Debit INR 640.00 Axis Bank A/c 4321 29-12-2026 10:30:45 '
            'UPI/P2M/111122223340/KUMAR STORE WhatsApp BAL to 919000000000 '
            'Not You? SMS BLOCKALL CustID to 919000000000',
        Direction.debit,
        64000,
        'Kumar Store',
        '4321',
      ),
      (
        'AX-AXISBK-S',
        'Credit INR 900.00 Axis Bank A/c 4321 29-12-2026 09:15:00 '
            'INB/111122223/ANITA R. Avl Bal INR 12500.00. Not you? SMS '
            'BLOCKCARD XX0099 to +919000000000 - Axis Bank',
        Direction.credit,
        90000,
        'Anita R',
        '4321',
      ),
      (
        'VM-AUBANK-S',
        'Dr INR 1,900.00 from A/c X4321 on 29-DEC-2026 -AU Bank',
        Direction.debit,
        190000,
        'Payment',
        '4321',
      ),
      (
        'VM-AUBANK-S',
        'Cr INR 45.00 - AU A/c X4321 29-DEC-2026',
        Direction.credit,
        4500,
        'Money received',
        '4321',
      ),
      (
        'AD-DOPBNK-S',
        'Account No. XXXXXXXX4321 DEBIT with amount Rs. 700.00 on '
            '29-12-2026. Balance: Rs.8000.00. [S11112222]',
        Direction.debit,
        70000,
        'Payment',
        '4321',
      ),
      (
        'AD-SBIINB-S',
        'Dear Customer, transaction number 1111 for Rs.415.00 by SBI Debit '
            'Card 4321 done at KUMAR STORE on 29Dec26 at 21:38:26. Your '
            'updated available balance is Rs.9000. If not done by you, '
            'forward this SMS to 9000000000 to block card.',
        Direction.debit,
        41500,
        'Kumar Store',
        '4321',
      ),
      (
        'VM-HSBCIN-S',
        'HSBC: Thank you for using HSBC Debit Card XXXXX43xx for INR 260.00 '
            'on 29-Dec-26 at KUMAR STORE .',
        Direction.debit,
        26000,
        'Kumar Store',
        null,
      ),
      (
        'VM-HSBCIN-S',
        'Your HSBC creditcard xxxxx4321 used at KUMAR STORE for INR 260.00 '
            'on 29-12-26.',
        Direction.debit,
        26000,
        'Kumar Store',
        '4321',
      ),
      (
        'VM-HDFCBK-S',
        'Payment Successful! Rs. 1500.50 from A/c ****4321 to KUMARPOWER via '
            'HDFC Bank NetBanking. Not you?Call 18000000000',
        Direction.debit,
        150050,
        'Kumarpower',
        '4321',
      ),
      (
        'VM-ONECRD-S',
        "You've fueled up for Rs. 350.00 at Kumar Fuels, Salem on card "
            'ending XX4321. Check here: example.com -OneCard',
        Direction.debit,
        35000,
        'Kumar Fuels',
        '4321',
      ),
      (
        'VM-AMEXIN-S',
        "Alert: You've spent INR 1,040.70 on your AMEX card ** 94321 at "
            'KUMAR STORE on 29 December 2026',
        Direction.debit,
        104070,
        'Kumar Store',
        '4321',
      ),
      (
        'VM-SCBANK-S',
        'Dear Customer, there is an NEFT credit of INR 4,800.00 in your '
            'account 123xxxx4321 on 29/12/2026.Available Balance:INR 9,885.05 '
            '-StanChart',
        Direction.credit,
        480000,
        'Bank transfer received',
        '4321',
      ),
      (
        'VM-SLICEIT-S',
        "You've got ₹565 from ANITA R in your slice bank a/c xx4321.",
        Direction.credit,
        56500,
        'Anita R',
        '4321',
      ),
    ]) {
      test(body.split(' ').take(7).join(' '), () {
        final p = parse(sender, body)!;
        expect(p.direction, direction);
        expect(p.amountPaise, paise);
        expect(p.payee, payee);
        expect(p.account, account);
      });
    }
  });

  group('the shop is found wherever the bank puts it', () {
    for (final (sender, body, payee) in [
      (
        'AX-AXISBK-S',
        'Spent INR 174 Axis Bank Card no. XX4321 29-12-26 21:35:56 IST Kumar '
            'Store Avl Limit: INR 6652.78 Not you? SMS BLOCK 4321 to '
            '919000000000',
        'Kumar Store',
      ),
      (
        'AX-AXISBK-S',
        'INR 209.00 debited from A/c no. XX994321 on KUMAR STORE 04-12-2026 '
            '13:13:27 IST. Avl bal: INR 9000. Not you? SMS BLOCKCARD XX0099 '
            'to +919000000000 - Axis Bank',
        'Kumar Store',
      ),
      (
        'VM-YESBNK-S',
        'INR 24.00 spent on YES BANK Card X4321 @UPI_KUMAR STORE 23-12-2026 '
            '11:51:19 am. Avl Lmt INR 9,012.60.',
        'Kumar Store',
      ),
      (
        'AD-ICICIT-S',
        'ICICI Bank Acc XX321 debited Rs. 916.00 on 10-Dec-26 InfoACH*KUMAR '
            'FINANCE.Avl Bal Rs. 5,311.86.To dispute call 1800000000',
        'Kumar Finance',
      ),
      (
        'VM-BDNSMS-S',
        'INR 180.00 debited from A/c XXXXXXXXXX4321 towards UPI/DR/'
            'D111122223341/Kumar Sto Value 16-DEC-2026 . Clear Bal is INR '
            '999.99. Bandhan Bank',
        'Kumar Sto',
      ),
      (
        'VM-NSDLPB-S',
        'A/c XX4321 debited Rs 50.00 on 20-Dec-26 for linked '
            'kumar.store@oksbi. UPI Ref 111122223342 - NSDLPB',
        'Kumar Store',
      ),
    ]) {
      test("$payee: ${body.split(" ").take(6).join(" ")}", () {
        final p = parse(sender, body)!;
        expect(p.direction, Direction.debit);
        expect(p.payee, payee);
      });
    }
  });

  test('SBI Card: words in look-alike letters are read', () {
    final p = parse(
      'VM-SBICRD-S',
      'Rs.90.00 𝗌𝗉𝖾𝗇𝗍 𝗈𝗇 𝗒𝗈𝗎𝗋 𝖲𝖡𝖨 𝖢𝗋𝖾𝖽𝗂𝗍 𝖢𝖺𝗋𝖽 𝖾𝗇𝖽𝗂𝗇𝗀 4321 at KUMARSTORE on '
          '29/12/26. 𝖳𝗋𝗑𝗇. 𝗇𝗈𝗍 𝖽𝗈𝗇𝖾 𝖻𝗒 𝗒𝗈𝗎? 𝖱𝖾𝗉𝗈𝗋𝗍 𝖺𝗍 example.com',
    )!;
    expect(p.amountPaise, 9000);
    expect(p.payee, 'Kumarstore');
    expect(SmsParser.plainLetters('𝗔𝘇 𝟬𝟵 ₹ é'), 'Az 09 ₹ é');
  });

  test('SBI Card: a subscription charged by e-mandate is a payment', () {
    final p = parse(
      'VM-SBICRD-S',
      'Transaction Successful! Rs.499.00 has been debited to your SBI Credit '
          'Card XX4321 against recurring e-mandate registered by you at '
          'merchant site. Details: Merchant: KUMARSTREAM SiHub ID: AbC1 '
          'Trxn. Ref. No.: 111122223343',
    )!;
    expect(p.amountPaise, 49900);
    expect(p.payee, 'Kumarstream');
  });

  test('interest paid on a deposit is money in', () {
    final p = parse(
      'VM-INDUSB-S',
      'Net interest INR 96.00 paid on your IndusInd Deposit No 371***004321 '
          'on 29/12/26. Call 18000000000 for assistance - IndusInd Bank',
    )!;
    expect(p.direction, Direction.credit);
    expect(p.payee, 'Money received');
  });

  test("a payee's UPI id or a similar sender doesn't name the bank", () {
    expect(SmsParser.bankName('', 'paid to kumar@oksbi from A/c XX1'), isNull);
    expect(
      SmsParser.bankName('VM-WBSCBL-S', ''),
      'West Bengal State Co-operative Bank',
    );
  });

  group('not payments', () {
    for (final (sender, body) in [
      (
        'VM-HDFCBK-S',
        'More spends, smaller payments. Convert Rs.3000 spent on your HDFC '
            'Bank Credit Card ending xx4321 to SmartEMI: example.com T&C',
      ),
      (
        'VM-HDFCBK-S',
        'Auto Pay HDFC Bank NACH Mandate : Rs. 90000.00 UMRN:HDFC1111 '
            'To:KumarFinance Freq ADHO received today for processing.',
      ),
      (
        'VM-HDFCBK-S',
        'Refund initiated: Amt: Rs.340.00 on HDFC Bank Credit Card 4321. To '
            'receive your Refund,please update your Bank details: TnC.',
      ),
      (
        'AD-ICICIT-S',
        'Auto debit of KUMARFIBER bill of Rs 1200.00 for 111122223344 not '
            'processed as bill already paid via ICICI Bank on 01-Dec-26',
      ),
      (
        'AD-ICICIT-S',
        'Get a Personal Loan up to Rs 10 lakh credited to your Savings '
            'Account through your ICICI Bank Credit Card. T&Cs apply.',
      ),
      (
        'AD-ICICIT-S',
        'ICICI BANK NEFT Transaction with reference number IN111122223345 '
            'for Rs. 2200.00 has been credited to the beneficiary account on '
            '01-12-2026 at 10:32:51',
      ),
      (
        'VM-ONECRD-S',
        'Hola! We have received payment against your OneCard for Rs. '
            '9,000.00 on 02 Dec 2026',
      ),
      (
        'VM-ONECRD-S',
        "You've attempted a transaction of Rs. 95.00 on Kumar Store on card "
            'ending XX4321. Transaction declined.',
      ),
    ]) {
      test(
        body.split(' ').take(7).join(' '),
        () => expect(parse(sender, body), isNull),
      );
    }
  });

  test('a note after a real payment does not hide it', () {
    final p = parse(
      'AD-ICICIT-S',
      'Your account has been debited with Rs 649.00 towards Kumarstream for '
          'AutoPay. RRN 111122223347. Duplicate request not processed as '
          'bill already paid.',
    )!;
    expect(p.amountPaise, 64900);
  });

  test('an offer after a real payment does not hide it', () {
    final p = parse(
      'AD-ICICIT-S',
      'Your account has been debited with Rs 649.00 towards Kumarstream for '
          'AutoPay. RRN 111122223346. Get a Personal Loan up to Rs 10 lakh.',
    )!;
    expect(p.amountPaise, 64900);
    expect(p.payee, 'Kumarstream');
  });
}
