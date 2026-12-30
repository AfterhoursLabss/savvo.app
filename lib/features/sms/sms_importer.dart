import '../../data/models/category.dart';
import '../../data/models/transaction.dart';
import '../../data/transaction_store.dart';
import 'payment_match.dart';
import 'sms_parser.dart';

/// One SMS as read from the phone.
class SmsMessage {
  /// Creates a message.
  const SmsMessage({
    required this.sender,
    required this.body,
    required this.received,
  });

  /// Sender ID, e.g. "AX-HDFCBK-S".
  final String sender;

  /// Full text.
  final String body;

  /// When the phone received it.
  final DateTime received;

  /// Stable id for this exact SMS, so re-scanning never adds it twice.
  String get stableId =>
      'sms-${fnv1aHex('$sender|${received.millisecondsSinceEpoch}|$body')}';
}

/// What an import did.
class SmsImportResult {
  /// Creates a result.
  const SmsImportResult({
    required this.added,
    required this.duplicates,
    required this.ignored,
    required this.banks,
    this.saved = const [],
    this.merged = 0,
    this.matchedTyped = 0,
  });

  /// Payments newly saved.
  final List<Transaction> added;

  /// Every payment this import wrote: [added], plus ones merged with the
  /// payment app alert that came before the bank's SMS.
  final List<Transaction> saved;

  /// SMS that turned out to be payments already logged from an app
  /// notification; the two were merged into one.
  final int merged;

  /// SMS that turned out to be payments the user had typed in; the two were
  /// merged into one.
  final int matchedTyped;

  /// Payments skipped because they were already known.
  final int duplicates;

  /// Messages that weren't payments (OTPs, promos, personal…).
  final int ignored;

  /// Banks seen in this batch, with how many payments each.
  final Map<String, int> banks;
}

/// Turns SMS into saved payments, without duplicates.
///
/// A payment is skipped when:
/// - this exact SMS was imported before (same [SmsMessage.stableId]);
/// - the user deleted it before (see [isDeletedSms]);
/// - the same text arrived again (banks and phones sometimes deliver one
///   SMS twice): within [duplicateWindow] when the text carries a reference,
///   balance or time (so it can't be a second payment), else 10 minutes;
/// - another payment already has the same reference, amount and direction
///   (bank and UPI app both texting about one payment);
/// - it is a biller's receipt (Vi, Airtel…) and the bank's debit for the
///   same amount is already there (and the other way round: a bank debit
///   replaces an earlier biller receipt);
/// - another payment has the same amount and direction within 3 minutes and
///   neither has a reference (the plan's "merge duplicates" rule).
///
/// A payment already logged from a payment app notification (Google Pay,
/// PhonePe…) is merged with its bank SMS instead (see [samePayment] and
/// [mergeSmsWithNotification]): one payment, the bank's values, both texts.
///
/// A debit and a credit that are the same money moving (own-account
/// transfer, reversal) are both kept but left out of totals; see
/// [findOwnTransfers].
class SmsImporter {
  /// Creates an importer that saves into [store], leaving out payments the
  /// user deleted ([deleted] gives their [deletedSmsKey]s).
  SmsImporter(this.store, {this.deleted});

  /// Where payments are saved.
  final TransactionStore store;

  /// Keys of payments the user deleted, read on every import.
  final Set<String> Function()? deleted;

  static const _window = Duration(minutes: 3);

  /// How far apart two copies of the same SMS text can arrive and still be
  /// treated as one payment.
  static const duplicateWindow = Duration(days: 2);

  /// Parses and saves [messages] (any order). Safe to call repeatedly with
  /// overlapping batches.
  ///
  /// [older] is for reading months of messages at once (turning SMS on, or
  /// again after the rules improve): a payment typed in by hand on the same
  /// day is then the same one ([typedTwin]). Not for new messages, where two
  /// ₹20 teas, one in cash, are two payments.
  Future<SmsImportResult> import(
    List<SmsMessage> messages, {
    bool older = false,
  }) async {
    final sorted = [...messages]
      ..sort((a, b) => a.received.compareTo(b.received));
    final known = [...store.transactions];
    final knownIds = {for (final t in known) t.id};
    String refKey(Transaction t) =>
        '${t.reference}|${t.amountPaise}|${t.direction.name}';
    final knownRefs = {
      for (final t in known)
        if (t.reference != null) refKey(t),
    };

    final categorizer = store.categories?.categorizer;
    final added = <Transaction>[];
    final merged = <Transaction>[];
    final mergedAway = <String>{};
    var matchedTyped = 0;
    final banks = <String, int>{};
    final deletedKeys = deleted?.call() ?? const <String>{};
    var duplicates = 0;
    var ignored = 0;

    bool sameText(Transaction t) => [...known, ...added].any(
      (o) =>
          o.rawSms != null &&
          smsTextKey(o.rawSms!) == smsTextKey(t.rawSms!) &&
          o.date.difference(t.date).abs() <= duplicateWindowFor(t),
    );

    bool nearDuplicate(Transaction t) => [...known, ...added].any(
      (o) =>
          o.source == TransactionSource.sms &&
          o.reference == null &&
          t.reference == null &&
          o.amountPaise == t.amountPaise &&
          o.direction == t.direction &&
          o.date.difference(t.date).abs() <= _window,
    );

    for (final m in sorted) {
      final parsed = SmsParser.parse(
        sender: m.sender,
        body: m.body,
        received: m.received,
      );
      if (parsed == null) {
        ignored++;
        continue;
      }
      // Use the user's categories and learned rules when available.
      // Biller receipts are bills; otherwise use the user's categories.
      final category = parsed.fromBiller
          ? parsed.category
          : categorizer?.categorize(
                  parsed.payee,
                  direction: parsed.direction,
                  text: m.body,
                ) ??
                parsed.category;
      final t = Transaction(
        id: m.stableId,
        amountPaise: parsed.amountPaise,
        payee: parsed.payee,
        category: category,
        date: parsed.date,
        direction: parsed.direction,
        source: TransactionSource.sms,
        rawSms: m.body,
        reference: parsed.reference,
        bank: parsed.bank,
        needsReview: category == Category.other,
        account: parsed.account,
        balancePaise: parsed.balancePaise,
      );
      if (knownIds.contains(t.id) || isDeletedSms(t, deletedKeys)) {
        duplicates++;
        continue;
      }
      // Logged from the payment app's notification: merge (a biller's
      // receipt too, which can come long after the app's alert).
      final twin = closestTwin(t, anyPayee: true, [
        for (final o in known)
          if (o.source == TransactionSource.notification) o,
      ]);
      if (twin != null) {
        final one = mergeSmsWithNotification(
          sms: t,
          notification: twin,
          smsWasSaved: false,
        );
        known
          ..remove(twin)
          ..add(one);
        mergedAway.add(twin.id);
        merged.add(one);
        knownIds.add(one.id);
        if (one.reference != null) knownRefs.add(refKey(one));
        continue;
      }
      final dupe =
          (parsed.fromBiller && hasBankDebitFor(t, [...known, ...added])) ||
          (t.reference != null && knownRefs.contains(refKey(t))) ||
          sameText(t) ||
          nearDuplicate(t);
      if (dupe) {
        duplicates++;
        continue;
      }
      final typed = older ? typedTwin(t, known) : null;
      if (typed != null) {
        final one = mergeSmsWithTyped(sms: t, typed: typed);
        known
          ..remove(typed)
          ..add(one);
        mergedAway.add(typed.id);
        merged.add(one);
        matchedTyped++;
        knownIds.add(one.id);
        if (one.reference != null) knownRefs.add(refKey(one));
        continue;
      }
      added.add(t);
      knownIds.add(t.id);
      if (t.reference != null) knownRefs.add(refKey(t));
      if (t.bank != null) {
        banks.update(t.bank!, (n) => n + 1, ifAbsent: () => 1);
      }
    }

    // A bank debit replaces a biller's receipt for the same payment.
    final replaced = billerReceiptsReplacedBy(added, [...known, ...added]);
    added.removeWhere((t) => replaced.contains(t.id));
    await store.removeAll(replaced.where(knownIds.contains));

    final fresh = [...added, ...merged];
    final paired = {
      for (final t in findOwnTransfers([...known, ...added], among: fresh))
        t.id: t,
    };
    final saved = [for (final t in added) paired.remove(t.id) ?? t];
    final mergedSaved = [for (final t in merged) paired.remove(t.id) ?? t];
    await store.removeAll(mergedAway);
    await store.addAll([...saved, ...mergedSaved]);
    if (paired.isNotEmpty) await store.updateAll(paired.values.toList());
    return SmsImportResult(
      added: saved,
      duplicates: duplicates,
      ignored: ignored,
      banks: banks,
      saved: [...saved, ...mergedSaved],
      merged: merged.length - matchedTyped,
      matchedTyped: matchedTyped,
    );
  }
}

/// How far apart a biller's receipt and the bank's debit for the same
/// payment can be.
const billerMatchWindow = Duration(days: 2);

/// True when [t] came from a biller's receipt (Vi, Airtel…), not a bank.
bool isFromBiller(Transaction t) =>
    t.rawSms != null && SmsParser.isBillerReceipt(t.rawSms!);

bool _sameBill(Transaction bank, Transaction biller) =>
    bank.isDebit &&
    biller.isDebit &&
    bank.amountPaise == biller.amountPaise &&
    bank.date.difference(biller.date).abs() <= billerMatchWindow;

/// True when [all] already has the bank's debit for biller receipt [t].
bool hasBankDebitFor(Transaction t, Iterable<Transaction> all) => all.any(
  (o) =>
      o.id != t.id &&
      o.source == TransactionSource.sms &&
      !isFromBiller(o) &&
      _sameBill(o, t),
);

/// Ids of biller receipts in [all] that a bank debit in [incoming] stands
/// for (the bank's message has the account and reference, so it wins).
Set<String> billerReceiptsReplacedBy(
  Iterable<Transaction> incoming,
  Iterable<Transaction> all,
) => {
  for (final bank in incoming)
    if (bank.source == TransactionSource.sms && !isFromBiller(bank))
      for (final o in all)
        if (o.id != bank.id && isFromBiller(o) && _sameBill(bank, o)) o.id,
};

/// How far apart two identical copies of [t]'s SMS may be and still be one
/// payment. Text with a reference, balance or time is unique to one payment,
/// so copies days apart are the same; bare text ("Rs 799 at NETFLIX") could
/// honestly repeat, so only copies minutes apart are merged.
Duration duplicateWindowFor(Transaction t) {
  final text = (t.rawSms ?? '').toLowerCase();
  final unique =
      t.reference != null ||
      RegExp(
        r'\b(bal|balance)\b|\d{1,2}:\d{2}|\b(ref|rrn|utr|upi)\w*\W{0,3}\d{6,}',
      ).hasMatch(text);
  return unique ? SmsImporter.duplicateWindow : const Duration(minutes: 10);
}

/// What Savvo remembers about a bank SMS payment the user deleted: a hash of
/// its text and when it was, or null when [t] didn't come from an SMS.
String? deletedSmsKey(Transaction t) => t.rawSms == null
    ? null
    : '${fnv1aHex(smsTextKey(t.rawSms!))}|${t.date.millisecondsSinceEpoch}';

/// True when [t] is a payment the user deleted before ([keys] from
/// [deletedSmsKey]). Compared like a duplicate, not by id: the same SMS has a
/// slightly different time when it arrives and when it's read from the inbox.
bool isDeletedSms(Transaction t, Set<String> keys) {
  if (keys.isEmpty || t.rawSms == null) return false;
  final hash = fnv1aHex(smsTextKey(t.rawSms!));
  return keys.any((key) {
    final [text, millis] = key.split('|');
    final date = DateTime.fromMillisecondsSinceEpoch(int.parse(millis));
    return text == hash &&
        date.difference(t.date).abs() <= duplicateWindowFor(t);
  });
}

/// The SMS text with case and spacing evened out, for spotting the same
/// message delivered twice.
String smsTextKey(String body) =>
    body.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();

/// Finds debits and credits in [all] that are the same money moving between
/// the user's own accounts (or a payment and its reversal), and returns them
/// marked [Transaction.excluded] with category Transfers, so they count
/// neither as spending nor as income.
///
/// A pair is the same amount in opposite directions, not already excluded,
/// with either the same reference, or (when one has no reference) different
/// banks within 10 minutes. A payment app's "Self transfer" alert (already
/// left out, alone or merged with its bank SMS, see [isSelfTransferAlert])
/// also takes the closest matching bank credit within 10 minutes with it:
/// not on the account the money left, not with a different reference, and
/// only once (a credit already left out as its partner counts).
/// When [among] is given, only pairs that include one of those payments are
/// returned (the rest were checked before).
List<Transaction> findOwnTransfers(
  List<Transaction> all, {
  List<Transaction>? among,
}) {
  final candidates = [
    for (final t in all)
      if (t.source == TransactionSource.sms && !t.excluded) t,
  ];
  final fresh = among == null ? null : {for (final t in among) t.id};
  final used = <String>{};
  final result = <Transaction>[];

  bool pairs(Transaction a, Transaction b) {
    if (a.direction == b.direction || a.amountPaise != b.amountPaise) {
      return false;
    }
    if (a.reference != null && b.reference != null) {
      return a.reference == b.reference;
    }
    return a.bank != null &&
        b.bank != null &&
        a.bank != b.bank &&
        a.date.difference(b.date).abs() <= const Duration(minutes: 10);
  }

  for (final debit in candidates.where((t) => t.isDebit)) {
    if (used.contains(debit.id)) continue;
    for (final credit in candidates.where((t) => !t.isDebit)) {
      if (used.contains(credit.id) || !pairs(debit, credit)) continue;
      if (fresh != null &&
          !fresh.contains(debit.id) &&
          !fresh.contains(credit.id)) {
        continue;
      }
      used
        ..add(debit.id)
        ..add(credit.id);
      for (final t in [debit, credit]) {
        result.add(
          t.copyWith(
            excluded: true,
            needsReview: false,
            category: Category.transfer,
          ),
        );
      }
      break;
    }
  }

  // The other half of a self transfer an app alert told us about: the
  // bank credit on the user's other account (or the debit, for a credit
  // alert). The alert may be alone or merged with its own bank SMS.
  bool partnerOf(Transaction anchor, Transaction o) =>
      o.id != anchor.id &&
      o.direction != anchor.direction &&
      o.amountPaise == anchor.amountPaise &&
      o.date.difference(anchor.date).abs() <= const Duration(minutes: 10) &&
      // Not the same account the money left: that's another payment.
      !(o.account != null &&
          anchor.account != null &&
          o.account == anchor.account &&
          o.bank == anchor.bank) &&
      !(o.reference != null &&
          anchor.reference != null &&
          o.reference != anchor.reference);
  for (final anchor in all.where(isSelfTransferAlert)) {
    if (used.contains(anchor.id)) continue;
    // Already paired (in an earlier import): its partner is left out too.
    final paired = all.any(
      (o) =>
          o.excluded && o.category == Category.transfer && partnerOf(anchor, o),
    );
    if (paired) continue;
    Transaction? best;
    for (final o in candidates) {
      if (used.contains(o.id) || !partnerOf(anchor, o)) continue;
      if (fresh != null &&
          !fresh.contains(anchor.id) &&
          !fresh.contains(o.id)) {
        continue;
      }
      if (best == null ||
          o.date.difference(anchor.date).abs() <
              best.date.difference(anchor.date).abs()) {
        best = o;
      }
    }
    if (best == null) continue;
    used
      ..add(anchor.id)
      ..add(best.id);
    result.add(
      best.copyWith(
        excluded: true,
        needsReview: false,
        category: Category.transfer,
      ),
    );
  }
  return result;
}

/// 64-bit FNV-1a hash as hex: short, stable across runs and platforms.
/// Used for payment ids.
String fnv1aHex(String input) {
  var hash = 0xcbf29ce484222325;
  const prime = 0x100000001b3;
  for (final unit in input.codeUnits) {
    hash ^= unit;
    hash = (hash * prime) & 0xFFFFFFFFFFFFFFFF;
  }
  return hash.toUnsigned(64).toRadixString(16);
}
