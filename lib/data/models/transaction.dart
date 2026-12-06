import 'category.dart';

/// Whether money left or entered the account.
enum Direction {
  /// Money spent (counts toward spending totals).
  debit,

  /// Money received (refunds, salary). Not counted as spending.
  credit,
}

/// How a transaction got into the app.
enum TransactionSource {
  /// Parsed from a bank SMS (Android receiver or iPhone Shortcut).
  sms,

  /// Typed or spoken by the user in Quick add.
  manual,

  /// Read from a payment app's notification (Google Pay, PhonePe…) on
  /// Android, for payments the bank sent no SMS about.
  notification,
}

/// One payment. Immutable; use [copyWith] to change fields.
class Transaction {
  /// Creates a transaction. [amountPaise] must be positive; [direction] says
  /// which way the money moved.
  Transaction({
    required this.id,
    required this.amountPaise,
    required this.payee,
    required Category category,
    required this.date,
    this.direction = Direction.debit,
    this.source = TransactionSource.manual,
    this.note,
    this.rawSms,
    this.reference,
    this.bank,
    this.needsReview = false,
    this.excluded = false,
    this.account,
    this.balancePaise,
    this.rawNotification,
    this.app,
  }) : categoryId = category.id,
       assert(amountPaise > 0, 'amountPaise must be positive');

  /// Stable unique id.
  final String id;

  /// Amount in paise (₹1 = 100). Always positive.
  final int amountPaise;

  /// Who was paid or who paid, e.g. "Swiggy".
  final String payee;

  /// Id of the assigned category (what is stored).
  final String categoryId;

  /// Assigned category, looked up live so renamed or recoloured custom
  /// categories show their current look. A deleted category reads as Other.
  Category get category => Category.byId(categoryId);

  /// When the payment happened (local time).
  final DateTime date;

  /// Debit (spent) or credit (received).
  final Direction direction;

  /// Where the transaction came from.
  final TransactionSource source;

  /// Optional user note.
  final String? note;

  /// Original SMS text, kept on the phone only so the user can check parsing.
  final String? rawSms;

  /// Bank/UPI reference number from the SMS, when known. Used to spot the
  /// same payment arriving twice.
  final String? reference;

  /// Bank that sent the SMS (e.g. "HDFC Bank"), for SMS payments.
  final String? bank;

  /// True when the app is unsure of the category or parse and wants the user
  /// to confirm.
  final bool needsReview;

  /// True when the user (or the self-transfer check) said this payment
  /// shouldn't count in totals: money moved between their own accounts, a
  /// reversal, a card bill. It still shows in lists, marked "Not counted".
  final bool excluded;

  /// Last digits of the bank account or card ("1234"), when known. Balance
  /// checks match payments to an account by this.
  final String? account;

  /// The account's balance right after this payment, in paise, when the
  /// bank SMS said it.
  final int? balancePaise;

  /// The payment app's notification text ("Paid ₹40 to Raju Tea Stall"),
  /// kept on the phone only. A payment can have both this and [rawSms] when
  /// the bank SMS and the app notification were merged.
  final String? rawNotification;

  /// Name of the payment app that notified about it ("Google Pay").
  final String? app;

  /// Where Savvo got this payment from, for the detail screen and Export:
  /// "Bank SMS", "Google Pay notification", "Bank SMS + Google Pay",
  /// "Added by you".
  String get sourceLabel => switch (source) {
    TransactionSource.sms when rawNotification != null =>
      'Bank SMS + ${app ?? 'payment app'}',
    TransactionSource.sms => 'Bank SMS',
    TransactionSource.notification => '${app ?? 'Payment app'} notification',
    TransactionSource.manual => 'Added by you',
  };

  /// True for money spent.
  bool get isDebit => direction == Direction.debit;

  /// True when this adds to "spent" / money out. Every spending total in
  /// the app (Home, Activity, Insights, Export) uses this.
  bool get countsAsSpend => isDebit && !excluded;

  /// True when this adds to "received" / money in.
  bool get countsAsIncome => !isDebit && !excluded;

  /// Returns a copy with the given fields replaced.
  Transaction copyWith({
    int? amountPaise,
    String? payee,
    Category? category,
    DateTime? date,
    Direction? direction,
    String? note,
    bool? needsReview,
    bool? excluded,
    String? account,
    int? balancePaise,
    String? rawNotification,
    String? app,
  }) {
    return Transaction(
      id: id,
      amountPaise: amountPaise ?? this.amountPaise,
      payee: payee ?? this.payee,
      category: category ?? this.category,
      date: date ?? this.date,
      direction: direction ?? this.direction,
      source: source,
      note: note ?? this.note,
      rawSms: rawSms,
      reference: reference,
      bank: bank,
      needsReview: needsReview ?? this.needsReview,
      excluded: excluded ?? this.excluded,
      account: account ?? this.account,
      balancePaise: balancePaise ?? this.balancePaise,
      rawNotification: rawNotification ?? this.rawNotification,
      app: app ?? this.app,
    );
  }
}
