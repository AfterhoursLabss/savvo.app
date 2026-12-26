import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';

import '../../data/models/transaction.dart';
import '../../data/settings_store.dart';
import '../../data/transaction_store.dart';
import 'evening_reminder.dart';
import 'local_notifier.dart';
import 'recap_reminder.dart';
import 'reminder_taps.dart';

/// The kinds of notification, each with its own switch in Settings.
enum ReminderKind {
  /// "₹420 saved", a while after a payment.
  saved,

  /// "Any small payments today?"
  evening,

  /// "Your week 51 recap is ready".
  recaps,
}

/// Savvo's own notifications: a quiet "saved" confirmation two minutes after
/// a bank SMS, an evening question about small payments, and a word when a
/// recap comes out.
///
/// Everything is made on the phone. When the user or the system says no,
/// nothing is scheduled and nothing is retried.
class Reminders extends ChangeNotifier with WidgetsBindingObserver {
  /// Creates the service.
  Reminders({
    required this.store,
    required this.settings,
    required this.notifier,
    required this.timer,
  });

  /// Payments.
  final TransactionStore store;

  /// Where the user's choices are kept.
  final SettingsStore settings;

  /// Shows the notifications.
  final LocalNotifier notifier;

  /// Waits before confirming saved payments.
  final ConfirmationTimer timer;

  bool _allowed = false;
  bool _started = false;
  int _waiting = 0;
  List<DateTime>? _evenings;

  List<RecapNotice>? _recaps;

  /// Which one the user was turning on when they left for system settings.
  ReminderKind? _allowing;

  /// Whether this phone can show them.
  bool get isSupported => notifier.isSupported;

  /// Whether the system lets Savvo show notifications. Checked at launch and
  /// on resume.
  bool get isAllowed => _allowed;

  /// Whether saved payments are confirmed: turned on and allowed.
  bool get confirmsSaved => _allowed && settings.confirmSaved;

  /// Whether the evening reminder shows: turned on and allowed.
  bool get remindsEvenings => _allowed && settings.eveningReminder;

  /// Whether new recaps are mentioned: turned on and allowed.
  bool get mentionsRecaps => _allowed && settings.recapNotes;

  /// Starts receiving taps and plans the next evenings. Never asks for
  /// permission. Call once at launch.
  Future<void> start() async {
    if (!isSupported || _started) return;
    _started = true;
    _waiting = store.needsReviewCount;
    WidgetsBinding.instance.addObserver(this);
    store.addListener(_onPayments);
    settings.addListener(_onSettings);
    await _quietly(() => notifier.start(ReminderTaps.deliver));
    await refresh();
  }

  /// Checks again whether notifications are allowed, and plans to match.
  Future<void> refresh() async {
    if (!isSupported) return;
    var allowed = false;
    await _quietly(() async => allowed = await notifier.isAllowed());
    final wanted = _allowing;
    if (allowed && wanted != null) {
      _allowing = null;
      await _keepOnly(wanted);
    }
    if (allowed != _allowed) {
      _allowed = allowed;
      notifyListeners();
    }
    await _plan();
  }

  /// Asks for permission (after the user was told what for) and returns
  /// whether notifications are allowed now.
  Future<bool> askPermission() async {
    await _quietly(notifier.requestPermission);
    await refresh();
    return _allowed;
  }

  /// Turns [kind] on or off. Turning one on asks for permission if needed;
  /// false means the system said no.
  Future<bool> turn(ReminderKind kind, {required bool on}) async {
    if (on && !_allowed) {
      if (!await askPermission()) return false;
      await _keepOnly(kind);
      return true;
    }
    await _save(kind, on: on);
    return true;
  }

  /// Without permission they all show as off, so after allowing one the
  /// others stay off instead of switching on by themselves.
  Future<void> _keepOnly(ReminderKind wanted) async {
    for (final kind in ReminderKind.values) {
      await _save(kind, on: kind == wanted);
    }
  }

  Future<void> _save(ReminderKind kind, {required bool on}) => switch (kind) {
    ReminderKind.saved => settings.setConfirmSaved(on: on),
    ReminderKind.evening => settings.setEveningReminder(on: on),
    ReminderKind.recaps => settings.setRecapNotes(on: on),
  };

  /// Opens Android's notification settings for Savvo, to allow or stop them.
  Future<void> openSettings() async {
    _allowing = null;
    await _quietly(notifier.openSettings);
  }

  /// Sends the user to Android's settings to allow notifications (needed once
  /// Android stops showing the prompt). When they come back with it allowed,
  /// [kind], the one they were turning on, is on.
  Future<void> openSettingsFor(ReminderKind kind) async {
    _allowing = kind;
    await _quietly(notifier.openSettings);
  }

  /// Payments were just saved from bank SMS while Savvo is running: confirm
  /// them in a while, together with any that follow.
  Future<void> paymentsSaved(List<Transaction> saved) async {
    if (!confirmsSaved) return;
    final ids = [
      for (final t in saved)
        if (t.countsAsSpend) t.id,
    ];
    if (ids.isEmpty) return;
    await settings.addPaymentsToConfirm(ids);
    await _quietly(timer.restart);
  }

  void _onPayments() {
    final waiting = store.needsReviewCount;
    final reviewedAll = _waiting > 0 && waiting == 0;
    _waiting = waiting;
    if (reviewedAll) {
      settings.setReviewedAllAt(store.now); // plans again via _onSettings
    } else {
      _plan();
    }
  }

  void _onSettings() {
    _plan();
    notifyListeners();
  }

  Future<void> _plan() async {
    await _planEvenings();
    await _planRecaps();
  }

  /// Schedules the coming recaps when they differ from what is scheduled.
  Future<void> _planRecaps() async {
    final notices = mentionsRecaps
        ? recapNotices(
            store.transactions,
            now: store.now,
            seen: settings.seenRecaps,
            cycle: settings.cycle,
          )
        : const <RecapNotice>[];
    if (listEquals(notices, _recaps)) return;
    _recaps = notices;
    await _quietly(() => notifier.scheduleRecaps(notices));
  }

  /// Schedules the coming evenings when they differ from what is scheduled.
  Future<void> _planEvenings() async {
    final times = remindsEvenings
        ? eveningReminders(
            now: store.now,
            minutes: settings.eveningReminderMinutes,
            payments: store.transactions,
            reviewedAllAt: settings.reviewedAllAt,
          )
        : const <DateTime>[];
    if (listEquals(times, _evenings)) return;
    _evenings = times;
    await _quietly(
      () => notifier.scheduleEvenings(times, const AddSmallPayments().payload),
    );
  }

  /// Notifications are a nicety: a failure is noted in debug builds and
  /// never reaches the user or stops anything else.
  Future<void> _quietly(Future<void> Function() work) async {
    try {
      await work();
    } on Object catch (e) {
      debugPrint('Reminders: $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    store.removeListener(_onPayments);
    settings.removeListener(_onSettings);
    super.dispose();
  }
}

/// Exposes [Reminders] to the widget tree.
class ReminderScope extends InheritedNotifier<Reminders> {
  /// Wraps [child].
  const ReminderScope({
    super.key,
    required Reminders reminders,
    required super.child,
  }) : super(notifier: reminders);

  /// The nearest service, subscribing to its changes.
  static Reminders of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ReminderScope>()!.notifier!;

  /// The nearest service without subscribing (for callbacks).
  static Reminders read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ReminderScope>()!.notifier!;
}
