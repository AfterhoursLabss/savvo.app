import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/features/notifications/notification_parser.dart';
import 'package:savvo/features/sms/sms_parser.dart';

/// Payment app notification formats. Every name, amount, account and
/// reference below is made up.
void main() {
  final at = DateTime(2026, 11, 20, 9, 15);
  const gpay = 'com.google.android.apps.nbu.paisa.user';
  const phonepe = 'com.phonepe.app';
  const paytm = 'net.one97.paytm';

  ParsedSms? parse(String title, String text, {String app = gpay}) =>
      NotificationParser.parse(
        PaymentNotification(
          packageName: app,
          key: 'k',
          title: title,
          text: text,
          posted: at,
        ),
      );

  group('money out', () {
    test('Paid ₹40 to a tea stall (no bank SMS for this one)', () {
      final p = parse('₹40 paid to Raju Tea Stall', 'UPI Ref 612345678901')!;
      expect(p.amountPaise, 4000);
      expect(p.direction, Direction.debit);
      expect(p.payee, 'Raju Tea Stall');
      expect(p.reference, '612345678901');
      expect(p.date, at);
      expect(p.confident, isTrue);
    });

    test('PhonePe "Paid ₹60 to …" with the bank account', () {
      final p = parse(
        'Payment successful',
        'Paid ₹60 to RAMESH AUTO from HDFC Bank ••1234',
        app: phonepe,
      )!;
      expect(p.amountPaise, 6000);
      expect(p.direction, Direction.debit);
      expect(p.payee, 'Ramesh Auto');
      expect(p.account, '1234');
      expect(p.bank, 'HDFC Bank');
    });

    test('Paytm "Payment of Rs.120 to … successful"', () {
      final p = parse(
        'Paytm',
        'Payment of Rs.120 to Sharma Snacks successful',
        app: paytm,
      )!;
      expect(p.amountPaise, 12000);
      expect(p.payee, 'Sharma Snacks');
      expect(p.category, Category.food);
    });

    test('a bank app names the VPA', () {
      final p = parse(
        'Debit alert',
        '₹35.00 debited from A/c XX5678 to VPA chai.point@okaxis',
        app: 'com.snapwork.hdfc',
      )!;
      expect(p.payee, 'Chai Point');
      expect(p.account, '5678');
      expect(p.bank, 'HDFC Bank');
    });

    test('UPI Lite payments count', () {
      final p = parse('Paid using UPI Lite', '₹20 paid to Raju Tea Stall')!;
      expect(p.amountPaise, 2000);
      expect(p.direction, Direction.debit);
    });

    test('no name: a fallback payee, marked unsure', () {
      final p = parse('Payment successful', '₹45 sent')!;
      expect(p.payee, 'UPI payment');
      expect(p.confident, isFalse);
    });
  });

  group('money in', () {
    test('Rahul paid you ₹500', () {
      final p = parse('Rahul Kumar paid you ₹500', '')!;
      expect(p.direction, Direction.credit);
      expect(p.amountPaise, 50000);
      expect(p.payee, 'Rahul Kumar');
    });

    test('name in the title, amount in the text', () {
      final p = parse('Anita Sharma', 'Paid you ₹1,200')!;
      expect(p.direction, Direction.credit);
      expect(p.payee, 'Anita Sharma');
    });

    test('Received ₹250 from …', () {
      final p = parse('Money received', 'Received ₹250 from amit.k@okicici')!;
      expect(p.direction, Direction.credit);
      expect(p.payee, 'Amit K');
    });

    test('a "received a payment" title before "… has paid you"', () {
      final p = parse(
        "You've received a payment",
        'Neha Verma has paid you ₹750',
      )!;
      expect(p.direction, Direction.credit);
      expect(p.amountPaise, 75000);
      expect(p.payee, 'Neha Verma');
      expect(p.confident, isTrue);
    });

    test('refunds are money in', () {
      final p = parse('Refund', '₹99 refunded to your account for Zepto')!;
      expect(p.direction, Direction.credit);
    });
  });

  group('own-account transfers', () {
    for (final (title, text) in [
      ('Self transfer of ₹5,000 successful', 'HDFC Bank ••1234 to SBI ••5678'),
      ('Money sent', '₹5,000 sent to self, from HDFC Bank ••1234'),
      ('Transfer successful', '₹5,000 transferred to your own account'),
    ]) {
      test(title, () {
        final p = parse(title, text, app: phonepe)!;
        expect(p.ownTransfer, isTrue);
        expect(p.amountPaise, 500000);
        expect(p.direction, Direction.debit);
        expect(p.payee, 'Self transfer');
        expect(p.category, Category.transfer);
      });
    }

    test('an ordinary payment is not one', () {
      expect(parse('₹40 paid to Raju Tea Stall', '')!.ownTransfer, isFalse);
    });

    test('paying someone from "your own bank account" is not one', () {
      final p = parse(
        'Payment successful',
        '₹1,200 paid to Ravi Kumar from your own bank account XX1234',
      )!;
      expect(p.ownTransfer, isFalse);
      expect(p.payee, 'Ravi Kumar');
    });
  });

  group('not payments', () {
    for (final (title, text) in [
      ('Rahul requested ₹500', 'Tap to pay'),
      ('Payment request', 'Ravi is requesting ₹200'),
      ('Payment failed', '₹40 to Raju Tea Stall could not be completed'),
      ('Payment pending', '₹40 to Raju is processing'),
      ('You won ₹10 cashback!', 'Scratch your card now'),
      ('Bill due', 'Your Airtel bill of ₹499 is due tomorrow. Pay now'),
      ('Wallet', '₹500 added to your Paytm wallet'),
      ('UPI Lite', '₹2,000 added to UPI Lite balance'),
      ('Get ₹100 off', 'on your next recharge. Offer ends soon'),
      ('Your order of ₹499 has shipped', 'Arriving today'),
      ('AutoPay set up', 'Mandate created for ₹199 Netflix'),
      ('Your OTP is 123456', 'for payment of ₹500'),
      // Paying the card bill: the money out is the bank debit or the app's
      // "Paid … to HDFC Credit Card"; the card's receipt would add it again
      // as money in.
      (
        'HDFC Bank',
        'Dear HDFCBANK Cardmember, Payment of Rs 5,000.00 received towards '
            'your Credit Card ending with 0329',
      ),
      ('Payment received', '₹5,000 received towards your credit card XX0329'),
    ]) {
      test(title, () => expect(parse(title, text), isNull));
    }

    test('apps outside the allowlist are ignored', () {
      expect(parse('Paid ₹40 to Raju', '', app: 'com.whatsapp'), isNull);
    });
  });

  group('ids', () {
    PaymentNotification n({String key = 'k', int minute = 15}) =>
        PaymentNotification(
          packageName: gpay,
          key: key,
          title: '₹20 paid to Raju Tea Stall',
          text: '',
          posted: DateTime(2026, 11, 20, 9, minute),
        );

    test('the same notification shown again has the same id', () {
      expect(n().stableId, n().stableId);
    });

    test('two chais a minute apart are two payments', () {
      expect(n().stableId, isNot(n(minute: 16).stableId));
    });
  });
}
