import '../../data/models/transaction.dart';

/// Money that left a bank account without Savvo logging it: the balance in
/// one bank SMS is lower than the previous SMS's balance minus what was
/// logged in between. Usually small UPI payments the bank didn't text about.
class BalanceGap {
  /// Creates a gap.
  const BalanceGap({
    required this.account,
    required this.bank,
    required this.since,
    required this.until,
    required this.amountPaise,
  });

  /// Last digits of the account ("1234").
  final String account;

  /// Bank name, when known.
  final String? bank;

  /// When the earlier balance was seen.
  final DateTime since;

  /// When the lower balance was seen.
  final DateTime until;

  /// How much is unaccounted for, in paise. Always more than ₹1.
  final int amountPaise;

  /// Stable id, for remembering that the user chose Ignore.
  String get id =>
      '${bank ?? ''}|$account|${since.millisecondsSinceEpoch}|'
      '${until.millisecondsSinceEpoch}';

  /// "HDFC Bank XX1234".
  String get accountLabel => '${bank ?? 'Account'} XX$account';
}

/// Smallest gap worth asking about (₹1, for rounding).
const minBalanceGapPaise = 100;

/// Finds [BalanceGap]s in [all] whose lower balance was seen in the last
/// [lookback] before [now], newest first, leaving out [dismissed] ids. With
/// [watchingSince], only gaps that start after it (when Savvo began
/// watching) count: older ones happened before anything could catch them.
///
/// For each account, every two bank SMS in a row that carry a balance are
/// compared: expected = earlier balance − debits + credits logged on that
/// account in between (including the later SMS's own payment, and payments
/// left out of totals, because they still moved money). The gap is
/// expected − the later balance.
///
/// Payments logged without an account (from an app alert that didn't name
/// the account, or added from a "Did you pay?" card, which records the
/// payment app) may explain part of a gap: each is counted once, toward
/// the first gap it fits in. Other hand-added payments only count when
/// they were added for that account (from the gap card), since cash spends
/// don't move the bank balance.
///
/// Never adds anything: the card asks the user.
List<BalanceGap> findBalanceGaps(
  List<Transaction> all, {
  required DateTime now,
  Set<String> dismissed = const {},
  Duration lookback = const Duration(days: 31),
  DateTime? watchingSince,
}) {
  String keyOf(Transaction t) => '${t.bank ?? ''}|${t.account}';
  final byAccount = <String, List<Transaction>>{};
  for (final t in all) {
    if (t.source == TransactionSource.sms &&
        t.account != null &&
        t.balancePaise != null) {
      byAccount.putIfAbsent(keyOf(t), () => []).add(t);
    }
  }

  final unattributed = [
    for (final t in all)
      if (t.account == null &&
          (t.source != TransactionSource.manual || t.app != null))
        t,
  ]..sort((a, b) => a.date.compareTo(b.date));
  final claimed = <String>{};
  final cutoff = now.subtract(lookback);
  final gaps = <BalanceGap>[];

  for (final points in byAccount.values) {
    points.sort((a, b) => a.date.compareTo(b.date));
    final account = points.first.account!;
    final bank = points.first.bank;
    final onAccount = [
      for (final t in all)
        if (t.account == account && (t.bank == null || t.bank == bank)) t,
    ];
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1];
      final b = points[i];
      if (b.date.isBefore(cutoff)) continue;
      if (watchingSince != null && a.date.isBefore(watchingSince)) continue;
      bool inWindow(Transaction t) =>
          t.id == b.id ||
          (t.id != a.id && t.date.isAfter(a.date) && !t.date.isAfter(b.date));
      var expected = a.balancePaise!;
      for (final t in onAccount.where(inWindow)) {
        expected += t.isDebit ? -t.amountPaise : t.amountPaise;
      }
      var gap = expected - b.balancePaise!;
      if (gap <= minBalanceGapPaise) continue;
      for (final t in unattributed) {
        if (!t.isDebit || claimed.contains(t.id) || !inWindow(t)) continue;
        if (t.amountPaise > gap) continue;
        gap -= t.amountPaise;
        claimed.add(t.id);
      }
      if (gap <= minBalanceGapPaise) continue;
      final found = BalanceGap(
        account: account,
        bank: bank,
        since: a.date,
        until: b.date,
        amountPaise: gap,
      );
      if (!dismissed.contains(found.id)) gaps.add(found);
    }
  }
  return gaps..sort((x, y) => y.until.compareTo(x.until));
}
