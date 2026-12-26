import 'dart:ui' show DartPluginRegistrant;

import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';

import '../../data/category_store.dart';
import '../../data/db/database.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/repositories/drift_transaction_repository.dart';
import '../../data/settings_store.dart';
import '../../data/transaction_store.dart';
import '../home_widget/widget_snapshot.dart';
import '../sms/sms_source.dart';
import '../sms/sms_sync.dart';
import 'android_notifier.dart';
import 'confirm_saved.dart';
import 'local_notifier.dart';
import 'saved_confirmation.dart';

/// Name of the task that confirms saved payments. `BankSmsReceiver.kt` starts
/// the same one when an SMS comes in while Savvo is closed: keep them equal.
const confirmSavedTask = 'savvo-confirm-saved';

/// Runs [savvoBackground] after [savedConfirmationDelay] through Android's
/// WorkManager.
class BackgroundConfirmationTimer implements ConfirmationTimer {
  /// Creates it.
  const BackgroundConfirmationTimer();

  /// Tells WorkManager which function to run. Call once at launch.
  static Future<void> register() => Workmanager().initialize(savvoBackground);

  @override
  Future<void> restart() => Workmanager().registerOneOffTask(
    confirmSavedTask,
    confirmSavedTask,
    initialDelay: savedConfirmationDelay,
    existingWorkPolicy: ExistingWorkPolicy.replace,
  );
}

/// Where Android starts Savvo's background work, without any screen.
@pragma('vm:entry-point')
void savvoBackground() {
  Workmanager().executeTask((task, _) async {
    if (task == confirmSavedTask) {
      try {
        await _confirmSaved();
      } on Object catch (e) {
        if (kDebugMode) debugPrint('Confirming saved payments failed: $e');
      }
    }
    // Always done: retrying would bring a late, surprising notification.
    // Payments that weren't logged are logged when Savvo opens.
    return true;
  });
}

Future<void> _confirmSaved() async {
  DartPluginRegistrant.ensureInitialized();
  final db = SavvoDatabase();
  try {
    final categories = CategoryStore(DriftCategoryRepository(db));
    await categories.load();
    final store = TransactionStore(
      repository: DriftTransactionRepository(db),
      categories: categories,
    );
    await store.load();
    final settings = await SettingsStore.load();
    await confirmSavedPayments(
      store: store,
      settings: settings,
      sms: SmsSync(
        store: store,
        settings: settings,
        source: PlatformSmsSource(),
      ),
      notifier: AndroidNotifier(),
    );
    await settings.saveWidgetSnapshot(widgetSnapshot(store, settings.cycle));
  } finally {
    await db.close();
  }
}
