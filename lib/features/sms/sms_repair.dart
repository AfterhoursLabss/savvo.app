import '../../data/categorize.dart';
import '../../data/models/category.dart';
import '../../data/models/transaction.dart';
import '../../data/transaction_store.dart';
import 'sms_importer.dart';
import 'sms_parser.dart';

/// Fills in the account and the balance after the payment on bank SMS
/// payments saved before Savvo read them (schema 5), so the missing-money
/// check also works on older payments. Returns how many changed.
Future<int> backfillSmsAccounts(TransactionStore store) async {
  final changed = <Transaction>[];
  for (final t in store.transactions) {
    final raw = t.rawSms;
    if (t.source != TransactionSource.sms || raw == null) continue;
    if (t.account != null && t.balancePaise != null) continue;
    final text = raw.replaceAll(RegExp(r'\s+'), ' ');
    final account = t.account ?? SmsParser.accountIn(text);
    final balance = t.balancePaise ?? SmsParser.balanceIn(text);
    if (account == t.account && balance == t.balancePaise) continue;
    changed.add(t.copyWith(account: account, balancePaise: balance));
  }
  await store.updateAll(changed);
  return changed.length;
}

/// Re-reads every stored bank SMS with the current parser rules and fixes
/// what older versions got wrong:
/// - direction (paid ↔ received) and amount;
/// - payee for cash withdrawals/deposits (was the ATM's address), for
///   payments that only had a fallback name, and for names that were never
///   one ("Rs.125.00", "KUMAR STORE.RRN 6291…");
/// - account digits and the balance after the payment;
/// - messages that aren't payments after all (card bill receipts, billers'
///   own receipts like Vi's "credited to Vi Payments") are removed;
/// - the same SMS saved twice (delivered twice) is kept once;
/// - billers' "payment successful" receipts become money out, unless the
///   bank's debit for the same payment is saved too;
/// - own-account transfers and reversals are paired and left out of totals.
///
/// The user's category choices (learned payee rules) are kept. Returns how
/// many payments changed or were removed. Safe to run more than once.
Future<int> repairSmsPayments(TransactionStore store) async {
  final categorizer = store.categories?.categorizer ?? const Categorizer();
  final changed = <String, Transaction>{};
  final remove = <String>{};

  // Same text delivered twice: keep the earliest copy.
  final seen = <String, List<Transaction>>{};
  for (final t in store.transactions.reversed) {
    final raw = t.rawSms;
    if (t.source != TransactionSource.sms || raw == null) continue;
    final copies = seen.putIfAbsent(smsTextKey(raw), () => []);
    if (copies.any(
      (o) => o.date.difference(t.date).abs() <= duplicateWindowFor(t),
    )) {
      remove.add(t.id);
    } else {
      copies.add(t);
    }
  }

  for (final t in store.transactions) {
    final raw = t.rawSms;
    if (t.source != TransactionSource.sms || raw == null) continue;
    if (remove.contains(t.id)) continue;
    final p = SmsParser.parseText(
      body: raw,
      received: t.date,
      fromBank: t.bank != null,
    );
    if (p == null) {
      remove.add(t.id);
      continue;
    }
    final cash =
        p.channel == PaymentChannel.atm ||
        p.channel == PaymentChannel.cashDeposit;
    final betterName =
        p.payee != t.payee &&
        (cash ||
            SmsParser.isGarbled(t.payee) ||
            (SmsParser.fallbackPayees.contains(t.payee) &&
                !SmsParser.fallbackPayees.contains(p.payee)));
    final payee = betterName ? p.payee : t.payee;
    final flipped = p.direction != t.direction;
    final sameBalance =
        (p.account ?? t.account) == t.account &&
        (p.balancePaise ?? t.balancePaise) == t.balancePaise;
    if (!flipped &&
        !betterName &&
        sameBalance &&
        p.amountPaise == t.amountPaise) {
      continue;
    }

    final userChose = categorizer.rules.containsKey(payeeKey(t.payee));
    Category? category;
    if (!userChose && (flipped || betterName)) {
      category = p.fromBiller
          ? p.category
          : categorizer.categorize(payee, direction: p.direction, text: raw);
    }
    changed[t.id] = t.copyWith(
      direction: p.direction,
      amountPaise: p.amountPaise,
      payee: payee,
      category: category,
      needsReview: category == null ? null : category == Category.other,
      account: p.account,
      balancePaise: p.balancePaise,
    );
  }

  var current = [
    for (final t in store.transactions)
      if (!remove.contains(t.id)) changed[t.id] ?? t,
  ];
  // A biller's receipt is dropped when the bank's debit is also saved.
  remove.addAll(billerReceiptsReplacedBy(current, current));
  current = [
    for (final t in current)
      if (!remove.contains(t.id)) t,
  ];
  for (final t in findOwnTransfers(current)) {
    changed[t.id] = t;
  }
  changed.removeWhere((id, _) => remove.contains(id));
  await store.removeAll(remove);
  await store.updateAll(changed.values.toList());
  return changed.length + remove.length;
}
