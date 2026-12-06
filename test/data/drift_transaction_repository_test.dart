import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/db/database.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/data/repositories/drift_transaction_repository.dart';
import 'package:savvo/data/transaction_store.dart';

void main() {
  late SavvoDatabase db;
  late DriftTransactionRepository repo;

  setUp(() {
    db = SavvoDatabase.forTesting(NativeDatabase.memory());
    repo = DriftTransactionRepository(db);
  });
  tearDown(() => db.close());

  final full = Transaction(
    id: 'sms-1',
    amountPaise: 25050,
    payee: 'Swiggy',
    category: Category.food,
    date: DateTime(2026, 11, 29, 13, 10),
    source: TransactionSource.sms,
    note: 'Lunch',
    rawSms: 'Rs 250.50 debited from A/c XX0000 to swiggy@fakebank',
    reference: '000000000001',
    needsReview: true,
    account: '0000',
    balancePaise: 1234050,
    rawNotification: 'Paid ₹250.50 to Swiggy',
    app: 'Google Pay',
  );

  test('round-trips every field', () async {
    expect(await repo.isEmpty(), isTrue);
    await repo.save(full);
    final loaded = (await repo.loadAll()).single;

    expect(loaded.id, full.id);
    expect(loaded.amountPaise, 25050);
    expect(loaded.payee, 'Swiggy');
    expect(loaded.category, Category.food);
    expect(loaded.date, full.date);
    expect(loaded.direction, Direction.debit);
    expect(loaded.source, TransactionSource.sms);
    expect(loaded.note, 'Lunch');
    expect(loaded.rawSms, full.rawSms);
    expect(loaded.reference, '000000000001');
    expect(loaded.needsReview, isTrue);
    expect(loaded.account, '0000');
    expect(loaded.balancePaise, 1234050);
    expect(loaded.rawNotification, 'Paid ₹250.50 to Swiggy');
    expect(loaded.app, 'Google Pay');
    expect(await repo.isEmpty(), isFalse);
  });

  test('save updates an existing row; delete removes it', () async {
    await repo.save(full);
    await repo.save(
      full.copyWith(category: Category.groceries, needsReview: false),
    );
    final loaded = (await repo.loadAll()).single;
    expect(loaded.category, Category.groceries);
    expect(loaded.needsReview, isFalse);

    await repo.delete('sms-1');
    expect(await repo.loadAll(), isEmpty);
  });

  test('a store backed by the database keeps data across reloads', () async {
    final store = TransactionStore(repository: repo);
    await store.load();
    final added = await store.addManual(
      amountPaise: 20000,
      payee: 'Petrol',
      category: Category.fuel,
    );

    // A fresh store over the same database = the app after a restart.
    final restarted = TransactionStore(repository: repo);
    await restarted.load();
    expect(restarted.byId(added.id)?.payee, 'Petrol');
  });

  test('upgrades a v1 database (adds the bank column) keeping rows', () async {
    final old = SavvoDatabase.forTesting(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(
            'CREATE TABLE payments (id TEXT NOT NULL PRIMARY KEY, '
            'amount_paise INTEGER NOT NULL, payee TEXT NOT NULL, '
            'category TEXT NOT NULL, date INTEGER NOT NULL, '
            'direction TEXT NOT NULL, source TEXT NOT NULL, note TEXT, '
            'raw_sms TEXT, reference TEXT, '
            'needs_review INTEGER NOT NULL DEFAULT 0)',
          );
          raw.execute(
            "INSERT INTO payments VALUES ('old', 5000, 'Chai', 'food', "
            "1790000000, 'debit', 'manual', NULL, NULL, NULL, 0)",
          );
          raw.execute('PRAGMA user_version = 1');
        },
      ),
    );
    addTearDown(old.close);
    final repo = DriftTransactionRepository(old);

    final rows = await repo.loadAll();
    expect(rows.single.payee, 'Chai');
    expect(rows.single.bank, isNull);

    await repo.save(rows.single.copyWith(note: 'kept'));
    await repo.saveAll([full]);
    expect((await repo.loadAll()).length, 2);
  });

  test('saveAll writes a batch', () async {
    await repo.saveAll([full, full.copyWith(payee: 'Swiggy 2')]);
    expect((await repo.loadAll()).single.payee, 'Swiggy 2');
  });
}
