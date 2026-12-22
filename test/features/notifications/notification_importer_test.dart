import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/data/repositories/transaction_repository.dart';
import 'package:savvo/data/transaction_store.dart';
import 'package:savvo/features/notifications/notification_importer.dart';
import 'package:savvo/features/notifications/notification_parser.dart';
import 'package:savvo/features/sms/payment_match.dart';
import 'package:savvo/features/sms/sms_importer.dart';

/// The same payment arriving as a bank SMS and an app notification, in
/// either order. Every name, number and reference is made up.
void main() {
  late TransactionStore store;
  late NotificationImporter notifications;
  late SmsImporter sms;

  setUp(() async {
    store = TransactionStore(repository: InMemoryTransactionRepository());
    await store.load();
    notifications = NotificationImporter(store);
    sms = SmsImporter(store);
  });

  final t0 = DateTime(2026, 11, 20, 9, 15);
  const gpay = 'com.google.android.apps.nbu.paisa.user';

  PaymentNotification note(
    String title, {
    String text = '',
    Duration after = Duration.zero,
    String app = gpay,
    String key = 'k1',
  }) => PaymentNotification(
    packageName: app,
    key: key,
    title: title,
    text: text,
    posted: t0.add(after),
  );

  SmsMessage bankSms(String body, {Duration after = Duration.zero}) =>
      SmsMessage(sender: 'VM-HDFCBK-S', body: body, received: t0.add(after));

  const smsNoName =
      'Rs.250.00 debited from A/c XX1234 on 20-11-26 by UPI. Avl Bal Rs.9,750.00';

  test(
    'a ₹40 payment with no bank SMS is logged from the notification',
    () async {
      final r = await notifications.import([
        note('₹40 paid to Raju Tea Stall'),
      ]);
      expect(r.added, hasLength(1));
      final t = store.transactions.single;
      expect(t.source, TransactionSource.notification);
      expect(t.amountPaise, 4000);
      expect(t.payee, 'Raju Tea Stall');
      expect(t.app, 'Google Pay');
      expect(t.sourceLabel, 'Google Pay notification');
    },
  );

  test('reading the same notification again adds nothing', () async {
    await notifications.import([note('₹40 paid to Raju Tea Stall')]);
    final again = await notifications.import([
      note('₹40 paid to Raju Tea Stall'),
    ]);
    expect(again.added, isEmpty);
    expect(store.transactions, hasLength(1));
  });

  test('two ₹20 chais a minute apart are two payments', () async {
    final r = await notifications.import([
      note('₹20 paid to Raju Tea Stall', key: 'a'),
      note(
        '₹20 paid to Raju Tea Stall',
        key: 'b',
        after: const Duration(minutes: 1),
      ),
    ]);
    expect(r.added, hasLength(2));
    expect(store.transactions, hasLength(2));
  });

  group('₹250 via SMS and notification is one payment', () {
    test('notification first, then the SMS', () async {
      await notifications.import([note('₹250 paid to Sharma Snacks')]);
      final r = await sms.import([
        bankSms(smsNoName, after: const Duration(minutes: 1)),
      ]);
      expect(r.added, isEmpty);
      expect(r.merged, 1);
      final t = store.transactions.single;
      expect(t.source, TransactionSource.sms);
      expect(t.payee, 'Sharma Snacks'); // the SMS named no one
      expect(t.account, '1234');
      expect(t.balancePaise, 975000);
      expect(t.rawSms, isNotNull);
      expect(t.rawNotification, '₹250 paid to Sharma Snacks');
      expect(t.sourceLabel, 'Bank SMS + Google Pay');
    });

    test('SMS first, then the notification', () async {
      await sms.import([bankSms(smsNoName)]);
      final r = await notifications.import([
        note('₹250 paid to Sharma Snacks', after: const Duration(seconds: 30)),
      ]);
      expect(r.added, isEmpty);
      expect(r.merged, 1);
      final t = store.transactions.single;
      expect(t.payee, 'Sharma Snacks');
      expect(t.rawNotification, isNotNull);
    });

    test('matched by UPI reference even minutes apart', () async {
      await notifications.import([
        note('₹250 paid to Sharma Snacks', text: 'UPI Ref 612345678901'),
      ]);
      await sms.import([
        bankSms(
          'Rs.250.00 debited from A/c XX1234 to VPA sharma@okaxis. '
          'UPI Ref 612345678901',
          after: const Duration(minutes: 20),
        ),
      ]);
      expect(store.transactions, hasLength(1));
    });

    test('the bank app and Google Pay both notifying is one', () async {
      await notifications.import([
        note('₹250 paid to Sharma Snacks'),
        note(
          'Debit alert',
          text: '₹250.00 debited from A/c XX1234 to Sharma Snacks',
          app: 'com.snapwork.hdfc',
          after: const Duration(seconds: 10),
        ),
      ]);
      expect(store.transactions, hasLength(1));
    });
  });

  group('self transfers seen only as an alert', () {
    const phonepe = 'com.phonepe.app';
    SmsMessage sbiCredit({Duration after = Duration.zero}) => SmsMessage(
      sender: 'VM-SBIINB-S',
      body:
          'Your A/c XX5678 is credited by Rs.5,000.00 on 20-11-26 by UPI. '
          'Avl Bal Rs.25,000.00',
      received: t0.add(after),
    );

    void expectNoTotals() {
      expect(store.transactions, hasLength(2));
      expect(
        store.transactions.every((t) => t.excluded),
        isTrue,
        reason: 'neither money out nor money in',
      );
    }

    test('alert first, then the bank credit on the other account', () async {
      final r = await notifications.import([
        note('Self transfer of ₹5,000 successful', app: phonepe),
      ]);
      expect(r.added.single.excluded, isTrue);
      expect(r.added.single.category, Category.transfer);
      await sms.import([sbiCredit(after: const Duration(minutes: 1))]);
      expectNoTotals();
    });

    test('alert merged with its debit SMS, then the credit', () async {
      await notifications.import([
        note(
          'Self transfer of ₹5,000 successful',
          text: 'HDFC Bank ••1234 to SBI ••5678',
          app: phonepe,
        ),
      ]);
      await sms.import([
        bankSms(
          'Rs.5,000.00 debited from A/c XX1234 on 20-11-26 by UPI.',
          after: const Duration(seconds: 20),
        ),
      ]);
      expect(store.transactions, hasLength(1)); // merged
      await sms.import([sbiCredit(after: const Duration(minutes: 1))]);
      expectNoTotals();
    });

    test('paired once: a later same-amount credit is real income', () async {
      await notifications.import([
        note('Self transfer of ₹5,000 successful', app: phonepe),
      ]);
      await sms.import([sbiCredit(after: const Duration(minutes: 1))]);
      // A friend sends ₹5,000 six minutes later, in a separate import.
      await sms.import([
        SmsMessage(
          sender: 'VM-SBIINB-S',
          body:
              'Your A/c XX5678 is credited by Rs.5,000.00 on 20-11-26 by '
              'UPI from Rahul. Ref 699999999999',
          received: t0.add(const Duration(minutes: 6)),
        ),
      ]);
      expect(store.transactions.where((t) => t.countsAsIncome), hasLength(1));
    });

    test(
      'a credit back on the account the money left is not its pair',
      () async {
        await notifications.import([
          note(
            'Self transfer of ₹5,000 successful',
            text: 'HDFC Bank ••1234 to SBI ••5678',
            app: phonepe,
          ),
        ]);
        await sms.import([
          bankSms(
            'Rs.5,000.00 credited to A/c XX1234 on 20-11-26. Refund from Zepto.',
            after: const Duration(minutes: 1),
          ),
          // 4+ minutes after the refund, so SMS de-dup keeps both.
          sbiCredit(after: const Duration(minutes: 5)),
        ]);
        final hdfc = store.transactions.firstWhere(
          (t) => t.account == '1234' && !t.isDebit,
        );
        final sbi = store.transactions.firstWhere((t) => t.account == '5678');
        expect(hdfc.countsAsIncome, isTrue);
        expect(sbi.excluded, isTrue);
      },
    );

    test('bank credit first, then the alert', () async {
      await sms.import([sbiCredit()]);
      expect(store.transactions.single.countsAsIncome, isTrue);
      await notifications.import([
        note(
          'Self transfer of ₹5,000 successful',
          app: phonepe,
          after: const Duration(minutes: 1),
        ),
      ]);
      expectNoTotals();
    });
  });

  group('categories survive a merge', () {
    test('a category the user set on the SMS payment is kept', () async {
      await sms.import([bankSms(smsNoName)]);
      final id = store.transactions.single.id;
      await store.setCategory(id, Category.health, learn: false);
      await notifications.import([
        note('₹250 paid to Sharma Snacks', after: const Duration(seconds: 30)),
      ]);
      final t = store.transactions.single;
      expect(t.category, Category.health);
      expect(t.payee, 'Sharma Snacks');
    });

    test('a category the user set on the alert payment is kept', () async {
      await notifications.import([note('₹250 paid to Sharma Snacks')]);
      await store.setCategory(
        store.transactions.single.id,
        Category.health,
        learn: false,
      );
      await sms.import([bankSms(smsNoName, after: const Duration(minutes: 1))]);
      expect(store.transactions.single.category, Category.health);
    });
  });

  group('names differ between the bank and the app', () {
    test(
      'money received: the app\'s contact name, the bank\'s UPI id',
      () async {
        await notifications.import([note('Mom paid you ₹500')]);
        await sms.import([
          bankSms(
            'Rs. 500.00 credited to HDFC Bank A/c XX1234 on 20-11-26 from VPA '
            'sunita.s@okhdfcbank (UPI 412345678901)',
            after: const Duration(seconds: 20),
          ),
        ]);
        final t = store.transactions.single;
        expect(t.direction, Direction.credit);
        expect(t.rawSms, isNotNull);
        expect(t.rawNotification, isNotNull);
      },
    );

    test('SMS first, then the alert with another name', () async {
      await sms.import([
        bankSms(
          'Rs.250.00 debited from A/c XX1234 to VPA paytmqr2810@paytm '
          'on 20-11-26',
        ),
      ]);
      await notifications.import([
        note('₹250 paid to Sharma Snacks', after: const Duration(seconds: 30)),
      ]);
      expect(store.transactions.single.rawNotification, isNotNull);
    });

    test('two ₹500 credits a moment apart pair by name first', () async {
      await notifications.import([
        note('Amit Verma paid you ₹500', key: 'a'),
        note(
          'Neha Rao paid you ₹500',
          key: 'b',
          after: const Duration(seconds: 30),
        ),
      ]);
      // Neha's SMS comes first and is closer in time to Amit's alert.
      await sms.import([
        bankSms(
          'Rs.500.00 credited to A/c XX1234 from VPA neha.rao@oksbi',
          after: const Duration(seconds: 10),
        ),
        bankSms(
          'Rs.500.00 credited to A/c XX1234 from VPA amit.verma@ybl',
          after: const Duration(seconds: 40),
        ),
      ]);
      expect(store.transactions, hasLength(2));
      for (final t in store.transactions) {
        final who = t.rawSms!.contains('neha') ? 'Neha' : 'Amit';
        expect(t.rawNotification, contains(who));
      }
    });

    test('payments saved twice before are merged once', () async {
      final alert = Transaction(
        id: 'ntf-1',
        amountPaise: 50000,
        payee: 'Mom',
        category: Category.income,
        date: t0,
        direction: Direction.credit,
        source: TransactionSource.notification,
        rawNotification: 'Mom paid you ₹500',
        app: 'Google Pay',
      );
      final bank = Transaction(
        id: 'sms-1',
        amountPaise: 50000,
        payee: 'sunita.s',
        category: Category.income,
        date: t0.add(const Duration(seconds: 20)),
        direction: Direction.credit,
        source: TransactionSource.sms,
        rawSms:
            'Rs. 500.00 credited to A/c XX1234 from VPA sunita.s@okhdfcbank',
      );
      final saved = TransactionStore(
        repository: InMemoryTransactionRepository([alert, bank]),
      );
      await saved.load();

      expect(await mergeSavedSmsAlertTwins(saved), 1);
      final t = saved.transactions.single;
      expect(t.id, 'sms-1');
      expect(t.rawNotification, 'Mom paid you ₹500');
      expect(t.app, 'Google Pay');
      expect(await mergeSavedSmsAlertTwins(saved), 0);
    });
  });

  group('a credit card bill reported twice is one payment', () {
    const cred = 'com.dreamplug.androidapp';
    const bankApp = 'com.snapwork.hdfc';
    // Card bill payments settle late, so the reports can be far apart.
    const later = Duration(minutes: 45);
    const credSms =
        'Rs.12,450.00 debited from A/c XX1234 to VPA cred.club@axisb on '
        '20-11-26. UPI Ref 633301112222';

    test('app alert first, the bank SMS 45 minutes later', () async {
      await notifications.import([note('₹12,450 paid to HDFC Credit Card')]);
      final r = await sms.import([bankSms(credSms, after: later)]);
      expect(r.added, isEmpty);
      expect(r.merged, 1);
      final t = store.transactions.single;
      expect(t.amountPaise, 1245000);
      expect(t.rawSms, isNotNull);
      expect(t.rawNotification, contains('Credit Card'));
    });

    test('the bank SMS first, the CRED alert hours later', () async {
      await sms.import([bankSms(credSms)]);
      final r = await notifications.import([
        note(
          '₹12,450 paid to ICICI Credit Card',
          app: cred,
          after: const Duration(hours: 5),
        ),
      ]);
      expect(r.added, isEmpty);
      expect(store.transactions, hasLength(1));
    });

    test('a bank SMS naming no one, an hour after the alert', () async {
      await notifications.import([note('₹12,450 paid to HDFC Credit Card')]);
      await sms.import([
        bankSms(
          'Rs.12,450.00 debited from A/c XX1234 on 20-11-26 by UPI.',
          after: const Duration(hours: 1),
        ),
      ]);
      expect(store.transactions, hasLength(1));
    });

    test('CRED and the bank app both notifying', () async {
      await notifications.import([
        note('₹12,450 paid to HDFC Credit Card', app: cred, key: 'a'),
        note(
          'Debit alert',
          text: '₹12,450.00 debited from A/c XX1234 for credit card bill',
          app: bankApp,
          key: 'b',
          after: later,
        ),
      ]);
      expect(store.transactions, hasLength(1));
    });

    test('still two payments: different UPI references', () async {
      await notifications.import([
        note('₹12,450 paid to HDFC Credit Card', text: 'UPI Ref 612345678901'),
      ]);
      await sms.import([bankSms(credSms, after: later)]);
      expect(store.transactions, hasLength(2));
    });

    test('still two payments: more than 2 days apart', () async {
      await notifications.import([note('₹12,450 paid to HDFC Credit Card')]);
      await sms.import([
        bankSms(
          'Rs.12,450.00 debited from A/c XX1234 to VPA cred.club@axisb on '
          '23-11-26. UPI Ref 633301112222',
          after: const Duration(days: 3),
        ),
      ]);
      expect(store.transactions, hasLength(2));
    });

    test('still two payments: the other one is a shop, not a card', () async {
      await notifications.import([note('₹500 paid to HDFC Credit Card')]);
      await sms.import([
        bankSms(
          'Rs.500.00 debited from A/c XX1234 to VPA kumarstores@okaxis on '
          '21-11-26.',
          after: const Duration(hours: 20),
        ),
      ]);
      expect(store.transactions, hasLength(2));
    });

    test('saved twice before this fix: merged once on upgrade', () async {
      final saved = TransactionStore(
        repository: InMemoryTransactionRepository([
          Transaction(
            id: 'sms-1',
            amountPaise: 1245000,
            payee: 'cred.club',
            category: Category.emi,
            date: t0,
            source: TransactionSource.sms,
            rawSms: credSms,
          ),
          Transaction(
            id: 'alert-1',
            amountPaise: 1245000,
            payee: 'HDFC Credit Card',
            category: Category.emi,
            date: t0.add(later),
            source: TransactionSource.notification,
            rawNotification: '₹12,450 paid to HDFC Credit Card',
            app: 'Google Pay',
          ),
          Transaction(
            id: 'alert-2',
            amountPaise: 1245000,
            payee: 'HDFC Credit Card',
            category: Category.emi,
            date: t0.add(const Duration(hours: 2)),
            source: TransactionSource.notification,
            rawNotification: 'Debit alert ₹12,450.00 for credit card bill',
            app: 'HDFC Bank',
          ),
        ]),
      );
      await saved.load();

      expect(await mergeSavedCardBillTwins(saved), 2);
      final t = saved.transactions.single;
      expect(t.id, 'sms-1');
      expect(t.rawNotification, isNotNull);
      expect(await mergeSavedCardBillTwins(saved), 0);
    });
  });

  group("a biller's receipt and the app's alert are one payment", () {
    // Paid Vi with Google Pay: the bank didn't text, Vi and the app did.
    const viReceipt =
        'SUCCESS: Your payment via Vi Auto Pay for Rs.299.00 was successful. '
        'Amount will be credited to your Vi account in 30 mins.';
    SmsMessage vi({Duration after = Duration.zero}) => SmsMessage(
      sender: 'VM-VIINFO',
      body: viReceipt,
      received: t0.add(after),
    );

    test('alert first, Vi receipt 10 minutes later', () async {
      await notifications.import([note('₹299 paid to Vi')]);
      final r = await sms.import([vi(after: const Duration(minutes: 10))]);
      expect(r.added, isEmpty);
      final t = store.transactions.single;
      expect(t.amountPaise, 29900);
      expect(t.rawSms, viReceipt);
      expect(t.rawNotification, '₹299 paid to Vi');
    });

    test('Vi receipt first, the alert an hour later', () async {
      await sms.import([vi()]);
      final r = await notifications.import([
        note('₹299 paid to Vi', after: const Duration(hours: 1)),
      ]);
      expect(r.added, isEmpty);
      expect(store.transactions, hasLength(1));
    });

    test('then the bank texts too: still one', () async {
      await notifications.import([note('₹299 paid to Vi')]);
      await sms.import([vi(after: const Duration(minutes: 10))]);
      await sms.import([
        bankSms(
          'Rs.299.00 debited from A/c XX1234 on 20-11-26 towards Vi. '
          'UPI Ref 655501234567',
          after: const Duration(hours: 2),
        ),
      ]);
      expect(store.transactions, hasLength(1));
      expect(store.transactions.single.amountPaise, 29900);
    });

    test('still two: different amounts, or days apart', () async {
      await notifications.import([note('₹199 paid to Vi')]);
      await sms.import([vi(after: const Duration(minutes: 10))]);
      expect(store.transactions, hasLength(2));
    });

    test('saved twice before this fix: merged once on upgrade', () async {
      await notifications.import([note('₹299 paid to Vi')]);
      final receipt = Transaction(
        id: 'vi-1',
        amountPaise: 29900,
        payee: 'Vi',
        category: Category.bills,
        date: t0.add(const Duration(minutes: 10)),
        source: TransactionSource.sms,
        rawSms: viReceipt,
      );
      await store.addAll([receipt]);
      expect(store.transactions, hasLength(2));
      expect(await mergeSavedSmsAlertTwins(store), 1);
      expect(store.transactions.single.id, 'vi-1');
    });
  });

  group('near-duplicates that are two payments', () {
    test('same amount, more than 3 minutes apart', () async {
      await notifications.import([note('₹250 paid to Sharma Snacks')]);
      await sms.import([bankSms(smsNoName, after: const Duration(minutes: 5))]);
      expect(store.transactions, hasLength(2));
    });

    test('money in and money out of the same amount', () async {
      await notifications.import([note('Rahul paid you ₹250')]);
      await sms.import([bankSms(smsNoName)]);
      expect(store.transactions, hasLength(2));
    });

    test('two ₹150 payments: both SMS first, then both alerts', () async {
      await sms.import([
        bankSms('Rs.150.00 debited from A/c XX1234. UPI Ref 611111111111'),
        bankSms(
          'Rs.150.00 debited from A/c XX1234. UPI Ref 622222222222',
          after: const Duration(minutes: 2),
        ),
      ]);
      expect(store.transactions, hasLength(2));
      // The second alert is closer in time to the first SMS, which the first
      // alert already took: it must pair with the second SMS.
      await notifications.import([
        note('₹150 paid to Sharma Snacks', key: 'a'),
        note(
          '₹150 paid to Sharma Snacks',
          key: 'b',
          after: const Duration(seconds: 50),
        ),
      ]);
      expect(store.transactions, hasLength(2));
      expect(
        store.transactions.every((t) => t.rawNotification != null),
        isTrue,
      );
    });

    test(
      'one SMS, two same-app alerts: the second is its own payment',
      () async {
        await sms.import([
          bankSms('Rs.150.00 debited from A/c XX1234 by UPI.'),
        ]);
        await notifications.import([
          note('₹150 paid to Sharma Snacks', key: 'a'),
          note(
            '₹150 paid to Sharma Snacks',
            key: 'b',
            after: const Duration(minutes: 1),
          ),
        ]);
        expect(store.transactions, hasLength(2));
      },
    );

    test('different UPI references', () async {
      await notifications.import([
        note('₹250 paid to Sharma Snacks', text: 'UPI Ref 612345678901'),
      ]);
      await sms.import([
        bankSms(
          'Rs.250.00 debited from A/c XX1234 to VPA sharma@okaxis. '
          'UPI Ref 699999999999',
        ),
      ]);
      expect(store.transactions, hasLength(2));
    });
  });

  test('payee names match loosely', () {
    expect(payeesMatch('RAJU TEA STALL', 'Raju Tea'), isTrue);
    expect(payeesMatch('Swiggy', 'swiggy limited'), isTrue);
    expect(payeesMatch('Amit Kumar', 'amit k'), isTrue);
    expect(payeesMatch('Zepto', 'Sharma Snacks'), isFalse);
  });
}
