import '../db/database.dart';
import '../models/transaction.dart';
import 'transaction_repository.dart';

/// Stores transactions in the on-device SQLite database, so they survive
/// restarts. This is the repository the app uses.
class DriftTransactionRepository implements TransactionRepository {
  /// Creates a repository over [db].
  DriftTransactionRepository(this._db);

  final SavvoDatabase _db;

  @override
  Future<List<Transaction>> loadAll() async {
    final rows = await _db.select(_db.payments).get();
    return [for (final r in rows) r.toTransaction()];
  }

  @override
  Future<void> save(Transaction transaction) =>
      _db.into(_db.payments).insertOnConflictUpdate(paymentFrom(transaction));

  @override
  Future<void> saveAll(List<Transaction> transactions) => _db.batch(
    (b) => b.insertAllOnConflictUpdate(_db.payments, [
      for (final t in transactions) paymentFrom(t),
    ]),
  );

  @override
  Future<void> delete(String id) =>
      (_db.delete(_db.payments)..where((p) => p.id.equals(id))).go();

  /// True when no payment has ever been stored.
  Future<bool> isEmpty() async =>
      (await (_db.select(_db.payments)..limit(1)).get()).isEmpty;
}
