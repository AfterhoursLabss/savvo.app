import '../../data/models/category.dart';
import '../../data/models/transaction.dart';
import '../../data/transaction_store.dart';
import 'sms_parser.dart';

/// How far apart a bank SMS and an app notification about the same payment
/// can be (when neither has the UPI reference).
const sameMomentWindow = Duration(minutes: 3);

/// How far apart two reports of one credit card bill payment can arrive.
/// Card payments (BBPS, CRED) often settle late, so the payment app's "Paid
/// ₹X to HDFC Credit Card" and the bank's debit SMS can be hours apart; the
/// same window as a biller's receipt and its bank debit.
const cardBillWindow = Duration(days: 2);

/// True when [t] is money out paying a credit card bill: "Paid ₹X to HDFC
/// Credit Card", "for credit card bill", a debit to CRED (cred.club). A
/// purchase made *with* a credit card doesn't count.
bool isCardBillPayment(Transaction t) =>
    t.isDebit && _cardBillPaid.hasMatch(_texts(t));

/// True when [t] could be the other report of a card bill payment: it says
/// little about the payee ("UPI payment") or mentions a card, CRED, a card
/// bill or a bill-pay service. A debit card purchase is not.
bool _mayBeCardBill(Transaction t) {
  if (hasNoPayee(t)) return true;
  final text = _texts(t);
  return !text.contains('debit card') && _cardBillHint.hasMatch(text);
}

String _texts(Transaction t) => [
  t.payee,
  t.rawSms,
  t.rawNotification,
].whereType<String>().join(' ').toLowerCase();

final _cardBillPaid = RegExp(
  r'\b(paid|payment|pay|paying|bill|dues|towards|to|for)\b.{0,40}\bcredit ?card\b'
  r'|\bcredit ?card\b.{0,20}\b(bill|dues|payment)\b'
  r'|\bcred\b|cred\.club|\bcard ?bill\b|\bcc (bill|payment|dues)\b',
);

final _cardBillHint = RegExp(
  r'credit ?card|\bcred\b|cred\.club|\bcc\b|card|bill ?(desk|pay)|bbps',
);

/// True when [a] and [b] are two reports (different sources or apps) of one
/// credit card bill payment: both money out, the same amount, within
/// [cardBillWindow], one clearly a card bill payment and the other possibly
/// one ([_mayBeCardBill]). Different UPI references are still two payments
/// (checked by [samePayment]).
bool sameCardBill(Transaction a, Transaction b) =>
    a.isDebit &&
    b.isDebit &&
    a.amountPaise == b.amountPaise &&
    a.date.difference(b.date).abs() <= cardBillWindow &&
    ((isCardBillPayment(a) && _mayBeCardBill(b)) ||
        (isCardBillPayment(b) && _mayBeCardBill(a)));

/// How far apart a biller's own receipt (Vi, Airtel…) and another report of
/// the same payment can arrive: AutoPay and app payments are often confirmed
/// by the biller well after the app's alert.
const billerReceiptWindow = Duration(days: 2);

/// True when [t] came from a biller's receipt SMS, not a bank or an app.
bool isBillerReceiptPayment(Transaction t) =>
    t.rawSms != null && SmsParser.isBillerReceipt(t.rawSms!);

/// True when one of [a] and [b] is a biller's receipt and the other another
/// report of it (a payment app's alert): both money out, the same amount,
/// within [billerReceiptWindow]. Paying Vi with Google Pay sends both, and
/// the bank often doesn't text at all.
bool sameBillerPayment(Transaction a, Transaction b) =>
    a.isDebit &&
    b.isDebit &&
    a.amountPaise == b.amountPaise &&
    a.date.difference(b.date).abs() <= billerReceiptWindow &&
    isBillerReceiptPayment(a) != isBillerReceiptPayment(b);

/// True when a payment app alert says the money moved between the user's
/// own accounts: "Self transfer", "sent to self", "transferred to your own
/// account", "between your accounts". Merely mentioning an account the
/// money came *from* ("from your own bank account") doesn't count.
bool isOwnTransferText(String text) =>
    _ownTransfer.hasMatch(text.toLowerCase());

final _ownTransfer = RegExp(
  r'\bself[- ]?transfer\b'
  r'|\b(sent|paid|transferred|moved|added) to (self|your own (bank )?(a/?c|account))\b'
  r'|\bbetween your (own )?accounts\b',
);

/// True when [t] is the user's own-account transfer as an app alert said
/// (alone, or merged with its bank SMS): left out of totals, in Transfers,
/// with the alert text saying so.
bool isSelfTransferAlert(Transaction t) =>
    t.excluded &&
    t.category == Category.transfer &&
    t.rawNotification != null &&
    isOwnTransferText(t.rawNotification!);

/// True when [t] has only a stand-in name ("UPI payment"), not a payee.
bool hasNoPayee(Transaction t) => SmsParser.fallbackPayees.contains(t.payee);

/// True when [a] and [b], from different sources (bank SMS, app
/// notification), are one payment:
/// - the same UPI reference and direction, or
/// - one credit card bill payment reported twice, up to [cardBillWindow]
///   apart (see [sameCardBill]), or
/// - a biller's receipt and the app's alert for it, up to
///   [billerReceiptWindow] apart (see [sameBillerPayment]), or
/// - the same amount and direction within [sameMomentWindow], with payees
///   that look alike or where one has no payee. With [anyPayee] the names
///   may differ: a bank SMS and a payment app name the other person
///   differently (the bank's "SUNITA S" or a UPI id, the app's contact name
///   "Mom"), so a bank SMS and an app alert are matched on amount and time.
///
/// Two different 12-digit UPI references mean two payments, however close.
bool samePayment(Transaction a, Transaction b, {bool anyPayee = false}) {
  if (a.direction != b.direction) return false;
  final ra = a.reference;
  final rb = b.reference;
  if (ra != null && rb != null) {
    if (ra == rb) return true;
    if (_upiRef.hasMatch(ra) && _upiRef.hasMatch(rb)) return false;
  }
  if (sameCardBill(a, b)) return true;
  if (sameBillerPayment(a, b)) return true;
  return a.amountPaise == b.amountPaise &&
      a.date.difference(b.date).abs() <= sameMomentWindow &&
      (anyPayee || _payeesAlike(a, b));
}

bool _payeesAlike(Transaction a, Transaction b) =>
    hasNoPayee(a) || hasNoPayee(b) || payeesMatch(a.payee, b.payee);

final _upiRef = RegExp(r'^\d{12}$');

const _filler = {
  'the',
  'and',
  'pvt',
  'ltd',
  'private',
  'limited',
  'store',
  'stores',
  'shop',
  'mr',
  'mrs',
  'ms',
};

/// Loose name match: "RAJU TEA STALL" ~ "Raju Tea", "swiggy" ~ "Swiggy
/// Limited", "amit k" ~ "Amit Kumar".
bool payeesMatch(String a, String b) {
  String norm(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
  final na = norm(a);
  final nb = norm(b);
  if (na.isEmpty || nb.isEmpty) return false;
  if (na == nb) return true;
  final ca = na.replaceAll(' ', '');
  final cb = nb.replaceAll(' ', '');
  if (ca.length >= 3 &&
      cb.length >= 3 &&
      (ca.contains(cb) || cb.contains(ca))) {
    return true;
  }
  Set<String> words(String s) => {
    for (final w in s.split(' '))
      if (w.length >= 3 && !_filler.contains(w)) w,
  };
  return words(na).intersection(words(nb)).isNotEmpty;
}

/// One payment from the bank's [sms] and the app's [notification]. The
/// bank's values win (amount, date, reference, account, balance); the
/// notification fills gaps (a real payee name instead of "UPI payment").
/// Both texts are kept so the user can see where it came from.
///
/// The category of the one already saved ([smsWasSaved] says which) wins,
/// since the user may have changed it; the newcomer's guess is only used
/// when the saved one is still an unconfirmed Other.
///
/// The result keeps the SMS payment's id.
Transaction mergeSmsWithNotification({
  required Transaction sms,
  required Transaction notification,
  required bool smsWasSaved,
}) {
  final payee = hasNoPayee(sms) && !hasNoPayee(notification)
      ? notification.payee
      : sms.payee;
  final saved = smsWasSaved ? sms : notification;
  final fresh = smsWasSaved ? notification : sms;
  final keepSaved = saved.category != Category.other || !saved.needsReview;
  final category = keepSaved ? saved.category : fresh.category;
  final needsReview = keepSaved ? saved.needsReview : fresh.needsReview;
  return Transaction(
    id: sms.id,
    amountPaise: sms.amountPaise,
    payee: payee,
    category: category,
    date: sms.date,
    direction: sms.direction,
    source: TransactionSource.sms,
    note: sms.note ?? notification.note,
    rawSms: sms.rawSms,
    reference: sms.reference ?? notification.reference,
    bank: sms.bank ?? notification.bank,
    needsReview: needsReview,
    excluded: sms.excluded || notification.excluded,
    account: sms.account ?? notification.account,
    balancePaise: sms.balancePaise,
    rawNotification: notification.rawNotification,
    app: notification.app,
  );
}

/// The payment the user typed in by hand that is the bank's [sms]: the same
/// amount and direction on the same day, the closest in time. Only for
/// reading older messages (see [SmsImporter.import]): they may have typed it
/// because Savvo hadn't.
Transaction? typedTwin(Transaction sms, Iterable<Transaction> candidates) {
  bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
  Transaction? best;
  for (final o in candidates) {
    if (o.source != TransactionSource.manual ||
        o.amountPaise != sms.amountPaise ||
        o.direction != sms.direction ||
        !sameDay(o.date, sms.date)) {
      continue;
    }
    if (best == null ||
        o.date.difference(sms.date).abs() <
            best.date.difference(sms.date).abs()) {
      best = o;
    }
  }
  return best;
}

/// One payment from the bank's [sms] and the one the user [typed]: their
/// name, category and note stay, the bank fills in the rest. The result keeps
/// the SMS payment's id.
Transaction mergeSmsWithTyped({
  required Transaction sms,
  required Transaction typed,
}) => Transaction(
  id: sms.id,
  amountPaise: sms.amountPaise,
  payee: hasNoPayee(typed) ? sms.payee : typed.payee,
  category: typed.category,
  date: sms.date,
  direction: sms.direction,
  source: TransactionSource.sms,
  note: typed.note,
  rawSms: sms.rawSms,
  reference: sms.reference,
  bank: sms.bank,
  needsReview: typed.needsReview,
  excluded: typed.excluded,
  account: sms.account,
  balancePaise: sms.balancePaise,
  app: typed.app,
);

/// The payment in [candidates] that [samePayment] (with [anyPayee]) says
/// is the same as [t], or null: one whose payee looks alike first, then the
/// closest in time.
Transaction? closestTwin(
  Transaction t,
  Iterable<Transaction> candidates, {
  bool anyPayee = false,
}) {
  Transaction? best;
  bool? bestAlike;
  for (final o in candidates) {
    if (o.id == t.id || !samePayment(o, t, anyPayee: anyPayee)) continue;
    final alike = _payeesAlike(o, t);
    if (best == null ||
        (alike && !bestAlike!) ||
        (alike == bestAlike &&
            o.date.difference(t.date).abs() <
                best.date.difference(t.date).abs())) {
      best = o;
      bestAlike = alike;
    }
  }
  return best;
}

/// Merges bank SMS payments and app alert payments already saved twice for
/// one payment (saved before names were allowed to differ): the alert is
/// folded into its SMS ([mergeSmsWithNotification]) and removed. Returns
/// how many were merged. Safe to run more than once.
Future<int> mergeSavedSmsAlertTwins(TransactionStore store) async {
  final sms = [
    for (final t in store.transactions)
      if (t.source == TransactionSource.sms && t.rawNotification == null) t,
  ];
  final alerts = [
    for (final t in store.transactions)
      if (t.source == TransactionSource.notification) t,
  ]..sort((a, b) => a.date.compareTo(b.date));
  final changed = <Transaction>[];
  final remove = <String>[];
  for (final alert in alerts) {
    final twin = closestTwin(alert, sms, anyPayee: true);
    if (twin == null) continue;
    sms.remove(twin);
    changed.add(
      mergeSmsWithNotification(
        sms: twin,
        notification: alert,
        smsWasSaved: true,
      ),
    );
    remove.add(alert.id);
  }
  if (changed.isEmpty) return 0;
  await store.updateAll(changed);
  await store.removeAll(remove);
  return changed.length;
}

/// Merges credit card bill payments saved twice before [sameCardBill]
/// existed: a bank SMS and its app alert hours apart are folded into one
/// ([mergeSavedSmsAlertTwins]), and a second app's alert about the same
/// card payment (CRED and the bank's app) is removed. Returns how many
/// duplicates went. Safe to run more than once.
Future<int> mergeSavedCardBillTwins(TransactionStore store) async {
  final merged = await mergeSavedSmsAlertTwins(store);
  final alerts = [
    for (final t in store.transactions)
      if (t.rawNotification != null) t,
  ]..sort((a, b) => a.date.compareTo(b.date));
  final kept = <Transaction>[];
  final remove = <String>[];
  for (final t in alerts) {
    final twin = kept.any(
      (k) =>
          k.app != t.app &&
          sameCardBill(k, t) &&
          !(k.reference != null &&
              t.reference != null &&
              k.reference != t.reference),
    );
    if (twin && t.rawSms == null) {
      remove.add(t.id);
    } else {
      kept.add(t);
    }
  }
  await store.removeAll(remove);
  return merged + remove.length;
}
