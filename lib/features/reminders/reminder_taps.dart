import 'package:flutter/foundation.dart' show visibleForTesting;

import 'saved_confirmation.dart';

/// Where a tapped notification leads.
sealed class ReminderTap {
  const ReminderTap();

  /// Reads a notification's [payload]. Anything unknown (an older version's
  /// notification) opens the payment list.
  factory ReminderTap.parse(String payload) => switch (payload.split(':')) {
    ['payment', final id, ...] => OpenPayment(id),
    ['small'] => const AddSmallPayments(),
    _ => const OpenPaymentList(),
  };

  /// What a tap on [confirmation] opens: the payment itself, or the list
  /// when there are several.
  factory ReminderTap.forSaved(SavedConfirmation confirmation) =>
      switch (confirmation.paymentId) {
        final id? => OpenPayment(id),
        null => const OpenPaymentList(),
      };

  /// The text stored in the notification, read back by [ReminderTap.parse].
  String get payload;
}

/// Open one payment, to check or change it.
class OpenPayment extends ReminderTap {
  /// Opens the payment with [id].
  const OpenPayment(this.id);

  /// The payment's id.
  final String id;

  @override
  String get payload => 'payment:$id';
}

/// Open the payment list, today first.
class OpenPaymentList extends ReminderTap {
  /// Creates it.
  const OpenPaymentList();

  @override
  String get payload => 'list';
}

/// Review what's waiting, or add a small payment when nothing is.
class AddSmallPayments extends ReminderTap {
  /// Creates it.
  const AddSmallPayments();

  @override
  String get payload => 'small';
}

/// Passes tapped notifications to the tab shell. A tap that comes before the
/// shell is showing (the tap that opened Savvo) waits until it calls
/// [listen]; only the latest one is kept.
abstract final class ReminderTaps {
  static void Function(ReminderTap tap)? _open;
  static ReminderTap? _waiting;

  /// Hands over a tap by its notification [payload].
  static void deliver(String payload) {
    final tap = ReminderTap.parse(payload);
    final open = _open;
    if (open != null) {
      open(tap);
    } else {
      _waiting = tap;
    }
  }

  /// Calls [open] for a tap that is waiting and every later one, until
  /// [stop].
  static void listen(void Function(ReminderTap tap) open) {
    _open = open;
    final tap = _waiting;
    _waiting = null;
    if (tap != null) open(tap);
  }

  /// Stops calling [open] (the shell went away); later taps wait again.
  static void stop(void Function(ReminderTap tap) open) {
    // ==, not identical: each tear-off of a method is a new closure.
    if (_open == open) _open = null;
  }

  /// Forgets the listener and any waiting tap (between tests).
  @visibleForTesting
  static void reset() {
    _open = null;
    _waiting = null;
  }
}
