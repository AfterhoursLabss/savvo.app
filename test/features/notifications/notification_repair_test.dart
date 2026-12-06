import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/data/repositories/transaction_repository.dart';
import 'package:savvo/data/transaction_store.dart';
import 'package:savvo/features/notifications/notification_repair.dart';

/// Every name, amount and card number below is made up.
void main() {
  final t0 = DateTime(2026, 12, 3, 10);

  Transaction alert(String id, String text, String payee, {Direction? dir}) =>
      Transaction(
        id: id,
        amountPaise: 75000,
        payee: payee,
        category: Category.other,
        date: t0,
        direction: dir ?? Direction.credit,
        source: TransactionSource.notification,
        rawNotification: text,
        app: 'HDFC Bank',
      );

  test('fixes alerts saved by older versions', () async {
    final store = TransactionStore(
      repository: InMemoryTransactionRepository([
        alert(
          'card',
          'HDFC Bank. Dear HDFCBANK Cardmember, Payment of Rs 5,000.00 '
              'received towards your Credit Card ending with 0329',
          'UPI received',
        ),
        alert(
          'named',
          "You've received a payment. Neha Verma has paid you ₹750",
          'UPI received',
        ),
        alert('fine', 'Rahul Kumar paid you ₹750', 'Rahul Kumar'),
      ]),
    );
    await store.load();

    expect(await repairNotificationPayments(store), 2);
    expect(
      store.transactions.map((t) => t.id),
      unorderedEquals(['named', 'fine']),
    );
    final named = store.transactions.firstWhere((t) => t.id == 'named');
    expect(named.payee, 'Neha Verma');
    expect(named.direction, Direction.credit);

    // Running again changes nothing.
    expect(await repairNotificationPayments(store), 0);
  });
}
