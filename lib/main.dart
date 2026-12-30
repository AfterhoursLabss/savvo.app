import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/analytics.dart';
import 'data/category_store.dart';
import 'data/db/database.dart';
import 'data/repositories/category_repository.dart';
import 'data/repositories/drift_transaction_repository.dart';
import 'data/repositories/sample_data.dart';
import 'data/settings_store.dart';
import 'data/transaction_store.dart';
import 'features/app_update/app_update_source.dart';
import 'features/app_usage/usage_source.dart';
import 'features/app_usage/usage_watch.dart';
import 'features/notifications/notification_source.dart';
import 'features/home_widget/home_widget_sync.dart';
import 'features/quick_add/quick_add_launches.dart';
import 'features/notifications/notification_sync.dart';
import 'features/reminders/android_notifier.dart';
import 'features/reminders/background.dart';
import 'features/reminders/local_notifier.dart';
import 'features/reminders/reminders.dart';
import 'features/sms/payment_match.dart';
import 'features/notifications/notification_repair.dart';
import 'features/sms/sms_repair.dart';
import 'features/sms/sms_source.dart';
import 'features/sms/sms_sync.dart';

/// Entry point. Opens the on-device database, loads payments and settings,
/// then runs [SavvoApp].
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final db = SavvoDatabase();
  final repository = DriftTransactionRepository(db);
  if (kDebugMode) await _seedSampleDataOnce(repository);

  // Categories first: payments look their category up by id.
  final categories = CategoryStore(DriftCategoryRepository(db));
  await categories.load();
  final store = TransactionStore(
    repository: repository,
    categories: categories,
  );
  final (settings, _) = await (SettingsStore.load(), store.load()).wait;
  await _repairOnUpgrade(store, settings);
  // Anonymous usage stats, if the user hasn't turned them off.
  unawaited(Analytics.init(enabled: settings.usageStats));
  if (settings.smsEnabled) await settings.startBalanceWatch();
  await settings.grandfatherUnlocks(
    hasCustomCategories: categories.custom.isNotEmpty,
  );

  final sms = SmsSync(
    store: store,
    settings: settings,
    source: PlatformSmsSource(),
  );
  // Catches up on bank SMS in the background if the user turned it on.
  unawaited(sms.start());
  // Payments from Google Pay, PhonePe… notifications, if access was given.
  final notifications = NotificationSync(
    store: store,
    source: PlatformNotificationSource(),
  );
  unawaited(notifications.start());
  // When payment apps were open, to ask about payments that left no SMS
  // or alert (money sent with Google Pay…), if usage access was given.
  final usage = UsageWatch(source: PlatformUsageSource());
  unawaited(usage.start());

  // Savvo's own notifications: quiet "saved" notes, an evening reminder and
  // new recaps.
  final android = Platform.isAndroid;
  if (android) unawaited(BackgroundConfirmationTimer.register());
  final reminders = Reminders(
    store: store,
    settings: settings,
    notifier: android ? AndroidNotifier() : const NoNotifier(),
    timer: android
        ? const BackgroundConfirmationTimer()
        : const NoConfirmationTimer(),
  );
  sms.onSaved = reminders.paymentsSaved;
  unawaited(reminders.start());

  // What the home screen widget draws while Savvo is closed.
  if (android) HomeWidgetSync(store: store, settings: settings).start();
  // Home screen widget taps, kept until the tab shell can open Quick add.
  unawaited(QuickAddLaunches.start());

  runApp(
    SavvoApp(
      store: store,
      settings: settings,
      sms: sms,
      notifications: notifications,
      usage: usage,
      reminders: reminders,
      categories: categories,
      updates: PlatformAppUpdateSource(),
    ),
  );
}

/// Debug builds only: fills an empty database with fake sample payments the
/// first time, so screens aren't blank during development. Never runs again
/// after that (even if you delete everything), and never in release builds.
Future<void> _seedSampleDataOnce(DriftTransactionRepository repository) async {
  const key = 'debug_sample_seeded';
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool(key) ?? false) return;
  if (await repository.isEmpty()) {
    for (final t in buildSampleTransactions(DateTime.now())) {
      await repository.save(t);
    }
  }
  await prefs.setBool(key, true);
}

/// Bump when the SMS parser or categorizer gets meaningfully smarter, so
/// payments imported by an older version are re-checked once.
///
/// - 2: smarter categories (fewer payments in Other).
/// - 3: money in vs out, cash withdrawals, own-account transfers; the SMS
///   inbox is re-read once to pick up messages older rules dropped.
/// - 4: billers' own receipts dropped, SMS delivered twice kept once.
/// - 5: billers' "your payment … was successful" receipts dropped.
/// - 6: billers' receipts count as money out (unless the bank's debit is
///   there); the inbox is re-read to restore ones version 5 dropped.
/// - 7: account and balance read from saved SMS (missing-money check).
/// - 8: a bank SMS and an app alert saved twice for one payment (names
///   differed) are merged.
/// - 9: restaurants and food places taken for people (Transfers) → Food.
/// - 10: app alerts re-read: credit card bill receipts (saved as money in)
///   removed; "You've received a payment. X has paid you" gets X's name.
/// - 11: credit card bills saved twice (bank SMS and app alert hours apart,
///   or two apps' alerts) merged into one.
/// - 12: a biller's receipt (Vi, Airtel…) and the app alert for the same
///   payment, saved twice, merged into one.
/// - 13: "Dr."/"Cr." and other ways banks write a payment (Canara, Union,
///   Bank of Baroda, South Indian Bank…); saved SMS re-read for amounts and
///   names that were wrong, and the inbox once more for what was dropped.
const _categorizerVersion = 13;

Future<void> _repairOnUpgrade(
  TransactionStore store,
  SettingsStore settings,
) async {
  const key = 'categorizer_version';
  final prefs = await SharedPreferences.getInstance();
  final from = prefs.getInt(key) ?? 1;
  if (from >= _categorizerVersion) return;
  if (from < 13) await repairSmsPayments(store);
  if (from < 13) await settings.clearLastSmsScan();
  if (from < 7) await backfillSmsAccounts(store);
  if (from < 8) await mergeSavedSmsAlertTwins(store);
  if (from < 10) await repairNotificationPayments(store);
  if (from < 11) await mergeSavedCardBillTwins(store);
  if (from < 12) await mergeSavedSmsAlertTwins(store);
  await store.recategorize();
  await prefs.setInt(key, _categorizerVersion);
}
