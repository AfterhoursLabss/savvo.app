import 'recap_reminder.dart';
import 'saved_confirmation.dart';

/// Shows and schedules Savvo's own notifications. The app uses the Android
/// one; tests pass a fake. Not to be confused with `features/notifications`,
/// which reads *payment apps'* notifications.
///
/// Nothing here comes from a server: every notification is made on the phone.
abstract interface class LocalNotifier {
  /// Whether this phone shows Savvo's notifications (Android only for now).
  bool get isSupported;

  /// Gets ready and calls [onTap] with the payload of every tapped
  /// notification, including the one that opened the app.
  Future<void> start(void Function(String payload) onTap);

  /// Whether the system lets Savvo show notifications.
  Future<bool> isAllowed();

  /// Asks for permission; true if granted. Android stops showing the prompt
  /// after two refusals and then answers false straight away.
  Future<bool> requestPermission();

  /// Opens Savvo's notification settings in the system.
  Future<void> openSettings();

  /// Shows [confirmation], opening [payload] when tapped.
  Future<void> showSaved(SavedConfirmation confirmation, String payload);

  /// Replaces the scheduled evening reminders with ones at [times] (none
  /// when empty), opening [payload] when tapped.
  Future<void> scheduleEvenings(List<DateTime> times, String payload);

  /// Replaces the scheduled recap notifications with [notices], at most one
  /// for each period.
  Future<void> scheduleRecaps(List<RecapNotice> notices);
}

/// For phones where Savvo shows no notifications: does nothing.
class NoNotifier implements LocalNotifier {
  /// Creates it.
  const NoNotifier();

  @override
  bool get isSupported => false;

  @override
  Future<void> start(void Function(String payload) onTap) async {}

  @override
  Future<bool> isAllowed() async => false;

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> openSettings() async {}

  @override
  Future<void> showSaved(
    SavedConfirmation confirmation,
    String payload,
  ) async {}

  @override
  Future<void> scheduleEvenings(List<DateTime> times, String payload) async {}

  @override
  Future<void> scheduleRecaps(List<RecapNotice> notices) async {}
}

/// Runs the "payments saved" notification later, even if Savvo is closed.
abstract interface class ConfirmationTimer {
  /// Starts the wait of [savedConfirmationDelay], or starts it over when one
  /// is already running, so payments close together share a notification.
  Future<void> restart();
}

/// For phones without the background task: never fires.
class NoConfirmationTimer implements ConfirmationTimer {
  /// Creates it.
  const NoConfirmationTimer();

  @override
  Future<void> restart() async {}
}
