import 'package:flutter/foundation.dart' show ChangeNotifier;

import 'categorize.dart';
import 'category_store.dart';
import 'models/category.dart';
import 'models/transaction.dart';
import 'repositories/transaction_repository.dart';

/// The single source of truth the UI reads from and writes to.
///
/// Holds all transactions in memory (newest first), persists changes through
/// a [TransactionRepository], and exposes the derived numbers screens need.
/// Call [load] once at startup. Listeners are notified after every change.
class TransactionStore extends ChangeNotifier {
  /// Creates a store backed by [repository].
  ///
  /// [clock] defaults to `DateTime.now`; tests pass a fixed clock so
  /// "this month" is predictable.
  TransactionStore({
    required this._repository,
    DateTime Function()? clock,
    this.categories,
  }) : _clock = clock ?? DateTime.now;

  final TransactionRepository _repository;

  /// Custom categories and learned rules. When set, category corrections are
  /// remembered and applied to other payments to the same payee.
  final CategoryStore? categories;
  final DateTime Function() _clock;
  List<Transaction> _transactions = const [];
  bool _loaded = false;
  int _idCounter = 0;

  /// All transactions, newest first. Unmodifiable.
  List<Transaction> get transactions => _transactions;

  /// True once [load] has finished.
  bool get isLoaded => _loaded;

  /// The current time according to the store's clock.
  DateTime get now => _clock();

  /// Reads everything from the repository. Safe to call again to refresh.
  Future<void> load() async {
    _setTransactions(await _repository.loadAll());
    _loaded = true;
    notifyListeners();
  }

  // ---- Derived data --------------------------------------------------------

  /// Money out (counted debits) in the calendar month containing [month],
  /// defaulting to the current month. The same number Export shows for
  /// "This month".
  int spentInMonth([DateTime? month]) =>
      _sumInMonth(month ?? now, (t) => t.countsAsSpend);

  /// Money in (counted credits) in the calendar month containing [month],
  /// defaulting to the current month.
  int receivedInMonth([DateTime? month]) =>
      _sumInMonth(month ?? now, (t) => t.countsAsIncome);

  /// Money out (counted debits) from [from] (inclusive) to [to]
  /// (exclusive).
  int spentBetween(DateTime from, DateTime to) =>
      _sumBetween(from, to, (t) => t.countsAsSpend);

  /// Money in (counted credits) from [from] (inclusive) to [to] (exclusive).
  int receivedBetween(DateTime from, DateTime to) =>
      _sumBetween(from, to, (t) => t.countsAsIncome);

  int _sumBetween(DateTime from, DateTime to, bool Function(Transaction) ok) =>
      _transactions
          .where((t) => ok(t) && !t.date.isBefore(from) && t.date.isBefore(to))
          .fold(0, (sum, t) => sum + t.amountPaise);

  int _sumInMonth(DateTime m, bool Function(Transaction) counts) =>
      _transactions
          .where(
            (t) =>
                counts(t) && t.date.year == m.year && t.date.month == m.month,
          )
          .fold(0, (sum, t) => sum + t.amountPaise);

  /// The [count] most recent transactions.
  List<Transaction> latest([int count = 5]) =>
      _transactions.take(count).toList(growable: false);

  /// Number of transactions the app wants the user to confirm.
  int get needsReviewCount => _transactions.where((t) => t.needsReview).length;

  /// Transactions the app wants the user to confirm, newest first.
  List<Transaction> get needsReview =>
      _transactions.where((t) => t.needsReview).toList(growable: false);

  /// Spending for every calendar day from [from] (inclusive) to [to]
  /// (exclusive), oldest first. Days without any, and days still to come,
  /// are included as 0.
  List<DaySpend> spendByDay(DateTime from, DateTime to) {
    final first = DateTime(from.year, from.month, from.day);
    final totals = <DateTime, (int paise, int payments)>{};
    for (final t in _transactions) {
      if (!t.countsAsSpend || t.date.isBefore(first) || !t.date.isBefore(to)) {
        continue;
      }
      final day = DateTime(t.date.year, t.date.month, t.date.day);
      final (paise, payments) = totals[day] ?? (0, 0);
      totals[day] = (paise + t.amountPaise, payments + 1);
    }
    return [
      for (
        var day = first;
        day.isBefore(to);
        day = DateTime(day.year, day.month, day.day + 1)
      )
        DaySpend(day, totals[day]?.$1 ?? 0, payments: totals[day]?.$2 ?? 0),
    ];
  }

  /// Banks that payments were logged from (via SMS), with how many each,
  /// most first.
  List<(String bank, int count)> get smsBanks {
    final counts = <String, int>{};
    for (final t in _transactions) {
      final b = t.bank;
      if (b != null) counts.update(b, (n) => n + 1, ifAbsent: () => 1);
    }
    return [for (final e in counts.entries) (e.key, e.value)]
      ..sort((a, b) => b.$2.compareTo(a.$2));
  }

  /// Looks up a transaction by id, or null if it was deleted.
  Transaction? byId(String id) {
    for (final t in _transactions) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// Transactions grouped by calendar day, newest day first. Each day's list
  /// keeps newest-first order. Optionally filtered by [query] (matches payee
  /// or note, case-insensitive), [category], [month] and [direction]
  /// (only money out or only money in).
  List<DayGroup> groupedByDay({
    String query = '',
    Category? category,
    DateTime? month,
    Direction? direction,
  }) {
    final q = query.trim().toLowerCase();
    final groups = <DayGroup>[];
    for (final t in _transactions) {
      if (month != null &&
          (t.date.year != month.year || t.date.month != month.month)) {
        continue;
      }
      if (category != null && t.category != category) continue;
      if (direction != null && t.direction != direction) continue;
      if (q.isNotEmpty &&
          !t.payee.toLowerCase().contains(q) &&
          !(t.note?.toLowerCase().contains(q) ?? false)) {
        continue;
      }
      final day = DateTime(t.date.year, t.date.month, t.date.day);
      if (groups.isEmpty || groups.last.day != day) {
        groups.add(DayGroup(day, []));
      }
      groups.last.transactions.add(t);
    }
    return groups;
  }

  /// Months that have at least one payment, newest first, with the amount
  /// spent in each (first day of the month at midnight).
  List<(DateTime month, int spentPaise)> get months {
    final spent = <DateTime, int>{};
    for (final t in _transactions) {
      final m = DateTime(t.date.year, t.date.month);
      spent.update(
        m,
        (v) => v + (t.countsAsSpend ? t.amountPaise : 0),
        ifAbsent: () => t.countsAsSpend ? t.amountPaise : 0,
      );
    }
    return [for (final e in spent.entries) (e.key, e.value)]
      ..sort((a, b) => b.$1.compareTo(a.$1));
  }

  /// Total spent per category between [from] (inclusive) and [to]
  /// (exclusive), largest first. Categories with no spending are omitted.
  List<CategoryTotal> totalsByCategory(DateTime from, DateTime to) {
    final totals = <Category, int>{};
    for (final t in _transactions) {
      if (!t.countsAsSpend || t.date.isBefore(from) || !t.date.isBefore(to)) {
        continue;
      }
      totals.update(
        t.category,
        (v) => v + t.amountPaise,
        ifAbsent: () => t.amountPaise,
      );
    }
    final list = [for (final e in totals.entries) CategoryTotal(e.key, e.value)]
      ..sort((a, b) => b.amountPaise.compareTo(a.amountPaise));
    return list;
  }

  // ---- Mutations -----------------------------------------------------------

  /// Adds a manually entered payment (a debit unless [direction] says
  /// money was received) and returns it. [bank] and [account] are set when
  /// it was added for a bank account's "Missing amount" card.
  Future<Transaction> addManual({
    required int amountPaise,
    required String payee,
    required Category category,
    Direction direction = Direction.debit,
    DateTime? date,
    String? note,
    String? bank,
    String? account,
    String? app,
  }) async {
    final t = Transaction(
      id: 'm-${now.microsecondsSinceEpoch}-${_idCounter++}',
      amountPaise: amountPaise,
      payee: payee,
      category: category,
      date: date ?? now,
      direction: direction,
      note: note,
      bank: bank,
      account: account,
      app: app,
    );
    await _repository.save(t);
    _setTransactions([..._transactions, t]);
    notifyListeners();
    return t;
  }

  /// Saves an edited [transaction] (matched by id).
  Future<void> update(Transaction transaction) async {
    await _repository.save(transaction);
    _setTransactions([
      for (final t in _transactions) t.id == transaction.id ? transaction : t,
    ]);
    notifyListeners();
  }

  /// Saves many edited transactions in one write and one notification.
  Future<void> updateAll(List<Transaction> changed) => _saveChanged(changed);

  /// Changes a transaction's category and marks it as reviewed.
  ///
  /// When [learn] is true (the user chose it) the choice is remembered for
  /// this payee, and other payments to the same payee that are still in
  /// Other or waiting for review get it too. Returns how many *other*
  /// payments were updated.
  Future<int> setCategory(
    String id,
    Category category, {
    bool learn = true,
  }) async {
    final t = byId(id);
    if (t == null) return 0;
    final changed = [t.copyWith(category: category, needsReview: false)];
    if (learn && categories != null) {
      await categories!.learn(t.payee, category);
      final key = payeeKey(t.payee);
      for (final o in _transactions) {
        if (o.id == id || payeeKey(o.payee) != key) continue;
        if (o.category == Category.other || o.needsReview) {
          changed.add(o.copyWith(category: category, needsReview: false));
        }
      }
    }
    await _saveChanged(changed);
    return changed.length - 1;
  }

  /// Re-runs automatic categorisation on SMS payments still in Other (and
  /// on money received, which older versions left in Other), and on
  /// payments out that older rules took for money to a person (Transfers)
  /// but are now known shops ("Taco Bell" → Food). Payments the user
  /// confirmed are left alone (a Transfer they chose is a learned rule, so
  /// it stays). Returns how many changed category.
  Future<int> recategorize() async {
    final categorizer = categories?.categorizer ?? const Categorizer();
    final changed = <Transaction>[];
    for (final t in _transactions) {
      final guessedPerson =
          t.category == Category.transfer &&
          t.isDebit &&
          !t.excluded &&
          t.source != TransactionSource.manual;
      if (guessedPerson) {
        final c = categorizer.categorize(
          t.payee,
          direction: t.direction,
          text: t.rawSms ?? t.rawNotification,
        );
        if (c != Category.transfer && c != Category.other) {
          changed.add(t.copyWith(category: c, needsReview: false));
        }
        continue;
      }
      if (t.source != TransactionSource.sms || t.category != Category.other) {
        continue;
      }
      if (!t.needsReview && t.isDebit) continue; // user confirmed "Other"
      final c = categorizer.categorize(
        t.payee,
        direction: t.direction,
        text: t.rawSms,
      );
      if (c != Category.other) {
        changed.add(t.copyWith(category: c, needsReview: false));
      }
    }
    await _saveChanged(changed);
    return changed.length;
  }

  Future<void> _saveChanged(List<Transaction> changed) async {
    if (changed.isEmpty) return;
    await _repository.saveAll(changed);
    final byId = {for (final c in changed) c.id: c};
    _setTransactions([for (final t in _transactions) byId[t.id] ?? t]);
    notifyListeners();
  }

  /// Adds many transactions in one write and one notification (SMS
  /// import). Ones whose id already exists are replaced.
  Future<void> addAll(List<Transaction> items) async {
    if (items.isEmpty) return;
    await _repository.saveAll(items);
    final byId = {for (final t in _transactions) t.id: t};
    for (final t in items) {
      byId[t.id] = t;
    }
    _setTransactions(byId.values.toList());
    notifyListeners();
  }

  /// Puts back a transaction that was deleted (used by Undo).
  Future<void> restore(Transaction transaction) async {
    if (byId(transaction.id) != null) return;
    await _repository.save(transaction);
    _setTransactions([..._transactions, transaction]);
    notifyListeners();
  }

  /// Deletes every transaction in [ids] with one notification (clean-ups).
  Future<void> removeAll(Iterable<String> ids) async {
    final gone = ids.toSet();
    if (gone.isEmpty) return;
    for (final id in gone) {
      await _repository.delete(id);
    }
    _setTransactions(_transactions.where((t) => !gone.contains(t.id)).toList());
    notifyListeners();
  }

  /// Deletes the transaction with [id].
  Future<void> delete(String id) async {
    await _repository.delete(id);
    _setTransactions(_transactions.where((t) => t.id != id).toList());
    notifyListeners();
  }

  void _setTransactions(List<Transaction> items) {
    final sorted = [...items]..sort((a, b) => b.date.compareTo(a.date));
    _transactions = List.unmodifiable(sorted);
  }
}

/// Transactions that happened on one calendar [day].
class DayGroup {
  /// Creates a group for [day] (time part is midnight).
  DayGroup(this.day, this.transactions);

  /// The day, at midnight local time.
  final DateTime day;

  /// That day's transactions, newest first.
  final List<Transaction> transactions;

  /// Money out on this day (counted debits).
  int get spentPaise => transactions
      .where((t) => t.countsAsSpend)
      .fold(0, (sum, t) => sum + t.amountPaise);

  /// Money in on this day (counted credits).
  int get receivedPaise => transactions
      .where((t) => t.countsAsIncome)
      .fold(0, (sum, t) => sum + t.amountPaise);
}

/// Amount spent in one [category].
class CategoryTotal {
  /// Creates a total.
  const CategoryTotal(this.category, this.amountPaise);

  /// The category.
  final Category category;

  /// Amount spent, in paise.
  final int amountPaise;
}

/// Amount spent on one calendar [day].
class DaySpend {
  /// Creates a day total.
  const DaySpend(this.day, this.paise, {this.payments = 0});

  /// The day, at midnight.
  final DateTime day;

  /// Spent that day, in paise.
  final int paise;

  /// How many payments that was.
  final int payments;
}
