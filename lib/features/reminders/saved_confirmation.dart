import '../../core/format/currency.dart';
import '../../data/models/transaction.dart';

/// How long after a bank SMS the "saved" notification waits. Not instant on
/// purpose: an alert the second you pay feels like being watched. Payments
/// saved in the meantime join the same notification.
const savedConfirmationDelay = Duration(minutes: 2);

/// The words of the one notification that confirms saved payments.
///
/// Copy rule: say what was saved and what a tap does. Never "detected",
/// "tracked" or "we saw".
class SavedConfirmation {
  const SavedConfirmation._({
    required this.title,
    required this.body,
    this.paymentId,
  });

  /// Builds the notification for [payments], or null when there is nothing
  /// to confirm. Only money that counts as spent is confirmed, so money
  /// received and transfers between the user's own accounts stay quiet.
  static SavedConfirmation? of(Iterable<Transaction> payments) {
    final spent = [
      for (final t in payments)
        if (t.countsAsSpend) t,
    ];
    if (spent.isEmpty) return null;
    if (spent.length == 1) {
      final t = spent.single;
      return SavedConfirmation._(
        title: '${formatRupees(t.amountPaise)} saved',
        body: '${t.payee} · ${t.category.label}. Tap to change.',
        paymentId: t.id,
      );
    }
    final total = spent.fold(0, (sum, t) => sum + t.amountPaise);
    return SavedConfirmation._(
      title: '${spent.length} payments saved',
      body: '${formatRupees(total)} total. Tap to review.',
    );
  }

  /// First line, e.g. "₹420 saved" or "3 payments saved".
  final String title;

  /// Second line, e.g. "Swiggy · Food. Tap to change."
  final String body;

  /// The payment a tap opens, or null when there are several (a tap then
  /// opens the list).
  final String? paymentId;
}
