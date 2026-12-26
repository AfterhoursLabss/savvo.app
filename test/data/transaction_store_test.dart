import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/data/repositories/transaction_repository.dart';
import 'package:savvo/data/transaction_store.dart';

void main() {
  final now = DateTime(2026, 11, 20, 12);

  Transaction tx(
    String id,
    int paise,
    DateTime date, {
    Category category = Category.food,
    Direction direction = Direction.debit,
    String payee = 'Shop',
    bool needsReview = false,
  }) => Transaction(
    id: id,
    amountPaise: paise,
    payee: payee,
    category: category,
    date: date,
    direction: direction,
    needsReview: needsReview,
  );

  Future<TransactionStore> storeWith(List<Transaction> seed) async {
    final store = TransactionStore(
      repository: InMemoryTransactionRepository(seed),
      clock: () => now,
    );
    await store.load();
    return store;
  }

  test('sorts newest first', () async {
    final store = await storeWith([
      tx('a', 100, DateTime(2026, 11, 1)),
      tx('b', 100, DateTime(2026, 11, 19)),
      tx('c', 100, DateTime(2026, 11, 10)),
    ]);
    expect(store.transactions.map((t) => t.id), ['b', 'c', 'a']);
  });

  test('spentInMonth counts only debits in the current month', () async {
    final store = await storeWith([
      tx('a', 25000, DateTime(2026, 11, 2)),
      tx('b', 5000, DateTime(2026, 11, 3), direction: Direction.credit),
      tx('c', 9900, DateTime(2026, 10, 30)),
    ]);
    expect(store.spentInMonth(), 25000);
  });

  test('groupedByDay groups and filters', () async {
    final store = await storeWith([
      tx('a', 100, DateTime(2026, 11, 20, 9), payee: 'Swiggy'),
      tx(
        'b',
        200,
        DateTime(2026, 11, 20, 8),
        payee: 'Uber',
        category: Category.travel,
      ),
      tx('c', 300, DateTime(2026, 11, 19), payee: 'Swiggy'),
    ]);
    final all = store.groupedByDay();
    expect(all.length, 2);
    expect(all.first.transactions.map((t) => t.id), ['a', 'b']);
    expect(all.first.spentPaise, 300);

    expect(
      store.groupedByDay(query: 'swig').expand((g) => g.transactions).length,
      2,
    );
    expect(
      store
          .groupedByDay(category: Category.travel)
          .single
          .transactions
          .single
          .id,
      'b',
    );
  });

  test('totalsByCategory sums debits in range, largest first', () async {
    final store = await storeWith([
      tx('a', 100, DateTime(2026, 11, 5)),
      tx('b', 500, DateTime(2026, 11, 6), category: Category.bills),
      tx('c', 300, DateTime(2026, 11, 7)),
      tx('d', 999, DateTime(2026, 10, 7), category: Category.bills),
    ]);
    final totals = store.totalsByCategory(
      DateTime(2026, 11),
      DateTime(2026, 12),
    );
    expect(totals.map((t) => (t.category, t.amountPaise)), [
      (Category.bills, 500),
      (Category.food, 400),
    ]);
  });

  test('mutations update state and notify', () async {
    final store = await storeWith([
      tx(
        'a',
        100,
        DateTime(2026, 11, 5),
        category: Category.other,
        needsReview: true,
      ),
    ]);
    var notified = 0;
    store.addListener(() => notified++);

    expect(store.needsReviewCount, 1);
    await store.setCategory('a', Category.shopping);
    expect(store.byId('a')!.category, Category.shopping);
    expect(store.needsReviewCount, 0);

    final added = await store.addManual(
      amountPaise: 20000,
      payee: 'Petrol',
      category: Category.fuel,
    );
    expect(store.transactions.first.id, added.id);

    await store.delete('a');
    expect(store.byId('a'), isNull);
    expect(notified, 3);
  });

  test('spendByDay covers every day of the range, with counts', () async {
    final store = await storeWith([
      tx('a', 100, DateTime(2026, 11, 20, 9)),
      tx('b', 50, DateTime(2026, 11, 20, 8)),
      tx('c', 300, DateTime(2026, 11, 18)),
      tx('before', 999, DateTime(2026, 11, 17, 23, 59)),
      tx('after', 999, DateTime(2026, 11, 22)),
      tx('in', 70, DateTime(2026, 11, 19), direction: Direction.credit),
    ]);
    final days = store.spendByDay(
      DateTime(2026, 11, 18),
      DateTime(2026, 11, 22),
    );
    expect(days.map((d) => d.day.day), [18, 19, 20, 21]);
    expect(days.map((d) => d.paise), [300, 0, 150, 0]);
    expect(days.map((d) => d.payments), [1, 0, 2, 0]);
  });

  test('restore puts a deleted transaction back', () async {
    final store = await storeWith([tx('a', 100, DateTime(2026, 11, 5))]);
    final t = store.byId('a')!;
    await store.delete('a');
    await store.restore(t);
    expect(store.byId('a'), isNotNull);
    expect(store.needsReview, isEmpty);
  });

  test('money in and out ignore excluded payments', () async {
    final store = await storeWith([
      tx('a', 25000, DateTime(2026, 11, 2)),
      tx('b', 300000, DateTime(2026, 11, 1), direction: Direction.credit),
      tx('c', 100000, DateTime(2026, 11, 5)).copyWith(excluded: true),
      tx(
        'd',
        100000,
        DateTime(2026, 11, 5),
        direction: Direction.credit,
      ).copyWith(excluded: true),
      tx('e', 7000, DateTime(2026, 10, 31), direction: Direction.credit),
    ]);
    expect(store.spentInMonth(), 25000);
    expect(store.receivedInMonth(), 300000);
    expect(store.receivedInMonth(DateTime(2026, 10)), 7000);
    final day = store.groupedByDay().firstWhere(
      (g) => g.day == DateTime(2026, 11, 5),
    );
    expect(day.spentPaise, 0);
    expect(day.receivedPaise, 0);
    expect(
      store
          .totalsByCategory(DateTime(2026, 11), DateTime(2026, 12))
          .single
          .amountPaise,
      25000,
    );
  });
}
