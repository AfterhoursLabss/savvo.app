import '../../data/settings_store.dart';
import '../../data/transaction_store.dart';
import '../sms/sms_sync.dart';
import 'local_notifier.dart';
import 'recap_reminder.dart';
import 'reminder_taps.dart';
import 'saved_confirmation.dart';

/// Runs two minutes after the last bank SMS, usually with Savvo closed: logs
/// the SMS that came in since the last scan, then shows one notification for
/// everything saved while waiting, and plans the recap notifications again.
///
/// Does nothing when the user turned the confirmation off, in Savvo or in the
/// system: payments are then logged the next time Savvo opens, as before.
Future<void> confirmSavedPayments({
  required TransactionStore store,
  required SettingsStore settings,
  required SmsSync sms,
  required LocalNotifier notifier,
}) async {
  if (!settings.confirmSaved || !await notifier.isAllowed()) {
    await settings.takePaymentsToConfirm();
    return;
  }
  // Without an earlier scan this would be the first import of 6 months of
  // SMS, which belongs to turning SMS on, not to a notification.
  if (settings.lastSmsScan != null) {
    final saved = (await sms.syncNow())?.saved ?? const [];
    if (saved.isNotEmpty) {
      await settings.markSavedInBackground();
      await settings.addPaymentsToConfirm([for (final t in saved) t.id]);
    }
  }
  final ids = await settings.takePaymentsToConfirm();
  // Looked up now: a payment deleted while waiting isn't confirmed, and one
  // that was recategorised shows its new category.
  final confirmation = SavedConfirmation.of(ids.map(store.byId).nonNulls);
  if (confirmation == null) return;
  await notifier.showSaved(
    confirmation,
    ReminderTap.forSaved(confirmation).payload,
  );
  // These may be what the next recap was waiting for, and Savvo may not be
  // opened before it comes out.
  if (settings.recapNotes) {
    await notifier.scheduleRecaps(
      recapNotices(
        store.transactions,
        now: store.now,
        seen: settings.seenRecaps,
        cycle: settings.cycle,
      ),
    );
  }
}
