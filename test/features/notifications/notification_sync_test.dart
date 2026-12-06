import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/data/repositories/transaction_repository.dart';
import 'package:savvo/data/transaction_store.dart';
import 'package:savvo/features/notifications/notification_parser.dart';
import 'package:savvo/features/notifications/notification_sync.dart';

import '../../helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  PaymentNotification paid(String title, {String key = 'k'}) =>
      PaymentNotification(
        packageName: 'com.phonepe.app',
        key: key,
        title: title,
        text: '',
        posted: testNow,
      );

  test('does nothing without Notification access', () async {
    final stores = await makeStores();
    final sync = stores.notifications;
    stores.notificationSource.queue.add(paid('Paid ₹40 to Raju Tea Stall'));
    await sync.start();
    expect(sync.hasAccess, isFalse);
    expect(stores.store.transactions, isEmpty);
    sync.dispose();
  });

  test('logs queued alerts at launch, then live ones', () async {
    final stores = await makeStores();
    final sync = stores.notifications;
    final source = stores.notificationSource..access = true;
    source.queue.add(paid('Paid ₹40 to Raju Tea Stall'));
    final live = <Transaction>[];
    sync.onNewPayments = live.addAll;

    await sync.start();
    expect(sync.hasAccess, isTrue);
    expect(stores.store.transactions.single.payee, 'Raju Tea Stall');
    expect(live, isEmpty); // queued ones are logged quietly

    source.post(paid('Paid ₹60 to Ramesh Auto', key: 'k2'));
    await pumpEventQueue();
    expect(live.single.payee, 'Ramesh Auto');
    expect(stores.store.transactions, hasLength(2));
    sync.dispose();
  });

  test('alerts that are not payments are dropped, never stored', () async {
    final stores = await makeStores();
    final source = stores.notificationSource..access = true;
    source.queue.add(paid('Ravi requested ₹200'));
    await stores.notifications.start();
    expect(stores.store.transactions, isEmpty);
    expect(source.queue, isEmpty);
    stores.notifications.dispose();
  });

  test('if saving fails, the alerts stay queued for the next try', () async {
    final stores = await makeStores();
    final source = stores.notificationSource..access = true;
    source.queue.add(paid('Paid ₹40 to Raju Tea Stall'));
    final failing = NotificationSync(
      store: TransactionStore(repository: _FailingRepository()),
      source: source,
    );
    await failing.drain();
    expect(source.queue, hasLength(1));

    await stores.notifications.drain();
    expect(source.queue, isEmpty);
    expect(stores.store.transactions.single.payee, 'Raju Tea Stall');
  });

  test(
    'an alert arriving while others are being saved is logged too',
    () async {
      final stores = await makeStores();
      final sync = stores.notifications;
      final source = stores.notificationSource..access = true;
      final live = <Transaction>[];
      sync.onNewPayments = live.addAll;
      await sync.start();

      source.queue.add(paid('Paid ₹40 to Raju Tea Stall'));
      final first = sync.drain(live: true);
      // Arrives mid-save: its event's drain is skipped, then re-run.
      source.post(paid('Paid ₹60 to Ramesh Auto', key: 'k2'));
      await first;
      await pumpEventQueue();
      expect(stores.store.transactions, hasLength(2));
      expect(live.map((t) => t.payee), contains('Ramesh Auto'));
      sync.dispose();
    },
  );
}

/// A database that can't be written to.
class _FailingRepository extends InMemoryTransactionRepository {
  @override
  Future<void> saveAll(List<Transaction> items) async =>
      throw StateError('disk full');

  @override
  Future<void> save(Transaction t) async => throw StateError('disk full');
}
