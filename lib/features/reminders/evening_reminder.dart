import '../../data/models/transaction.dart';

/// First line of the evening reminder.
const eveningReminderTitle = 'Any small payments today?';

/// Second line of the evening reminder.
const eveningReminderBody =
    'Chai, auto, snacks… tap to add them in a few seconds.';

/// Default time of the evening reminder, in minutes after midnight: 9:00 pm.
const defaultEveningReminderMinutes = 21 * 60;

/// True when the evening reminder has nothing to ask on [day]: the user
/// already added a payment they made that day by hand, or went through
/// everything waiting for review that day ([reviewedAllAt]) and nothing new
/// is waiting since.
bool skipsEveningReminder({
  required DateTime day,
  required Iterable<Transaction> payments,
  DateTime? reviewedAllAt,
}) {
  final addedByHand = payments.any(
    (t) =>
        t.source == TransactionSource.manual &&
        t.isDebit &&
        _sameDay(t.date, day),
  );
  if (addedByHand) return true;
  return reviewedAllAt != null &&
      _sameDay(reviewedAllAt, day) &&
      !payments.any((t) => t.needsReview);
}

/// When the evening reminder should next show, at [minutes] after midnight
/// local time: today, or tomorrow when that time has passed or today is
/// skipped (see [skipsEveningReminder]).
DateTime nextEveningReminder({
  required DateTime now,
  required int minutes,
  required Iterable<Transaction> payments,
  DateTime? reviewedAllAt,
}) {
  DateTime at(int day) =>
      DateTime(now.year, now.month, day, minutes ~/ 60, minutes % 60);
  final today = at(now.day);
  final skip = skipsEveningReminder(
    day: now,
    payments: payments,
    reviewedAllAt: reviewedAllAt,
  );
  return today.isAfter(now) && !skip ? today : at(now.day + 1);
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
