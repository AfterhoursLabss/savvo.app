import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:savvo/features/unlocks/unlocks.dart';
import 'package:savvo/data/app_scope.dart';
import 'package:savvo/data/category_store.dart';
import 'package:savvo/data/repositories/category_repository.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/data/repositories/transaction_repository.dart';
import 'package:savvo/data/settings_store.dart';
import 'package:savvo/data/transaction_store.dart';
import 'package:savvo/features/app_usage/usage_source.dart';
import 'package:savvo/features/app_usage/usage_watch.dart';
import 'package:savvo/features/notifications/notification_parser.dart';
import 'package:savvo/features/notifications/notification_source.dart';
import 'package:savvo/features/notifications/notification_sync.dart';
import 'package:savvo/features/reminders/local_notifier.dart';
import 'package:savvo/features/reminders/recap_reminder.dart';
import 'package:savvo/features/reminders/reminders.dart';
import 'package:savvo/features/reminders/saved_confirmation.dart';
import 'package:savvo/features/sms/sms_importer.dart';
import 'package:savvo/features/sms/sms_source.dart';
import 'package:savvo/features/sms/sms_sync.dart';
import 'package:savvo/widgets/theme_reveal.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Fixed "now" used across widget tests (Friday 20 Nov 2026, noon).
final testNow = DateTime(2026, 11, 20, 12);

/// Stores built for a widget test.
class TestStores {
  /// Creates the pair.
  TestStores(this.store, this.settings, this.smsSource)
    : sms = SmsSync(store: store, settings: settings, source: smsSource),
      notifications = NotificationSync(
        store: store,
        source: FakeNotificationSource(),
      ),
      usage = UsageWatch(source: FakeUsageSource(), clock: () => testNow),
      reminders = Reminders(
        store: store,
        settings: settings,
        notifier: FakeNotifier(),
        timer: FakeConfirmationTimer(),
      );

  /// Custom categories and learned rules.
  CategoryStore get categories => store.categories!;

  /// Transactions.
  final TransactionStore store;

  /// Preferences (backed by in-memory SharedPreferences).
  final SettingsStore settings;

  /// Fake phone inbox.
  final FakeSmsSource smsSource;

  /// SMS sync over [smsSource].
  final SmsSync sms;

  /// Payment notification sync over a [FakeNotificationSource].
  final NotificationSync notifications;

  /// When payment apps were open, over a [FakeUsageSource].
  final UsageWatch usage;

  /// Savvo's own notifications, over a [FakeNotifier].
  final Reminders reminders;

  /// The fake behind [reminders].
  FakeNotifier get notifier => reminders.notifier as FakeNotifier;

  /// The wait behind [reminders].
  FakeConfirmationTimer get confirmationTimer =>
      reminders.timer as FakeConfirmationTimer;

  /// The fake behind [usage].
  FakeUsageSource get usageSource => usage.source as FakeUsageSource;

  /// The fake behind [notifications].
  FakeNotificationSource get notificationSource =>
      notifications.source as FakeNotificationSource;
}

/// In-memory stand-in for Android's payment notifications.
class FakeNotificationSource implements NotificationSource {
  /// Whether the user allowed Notification access.
  bool access = false;

  /// Notifications waiting to be read and saved.
  final queue = <PaymentNotification>[];

  /// Times the app opened Notification access.
  int settingsOpened = 0;

  final _changes = StreamController<void>.broadcast();

  /// Simulates a payment notification arriving while the app is open.
  void post(PaymentNotification n) {
    queue.add(n);
    _changes.add(null);
  }

  @override
  bool get isSupported => true;

  @override
  Future<bool> hasAccess() async => access;

  @override
  Future<void> openAccessSettings() async => settingsOpened++;

  @override
  Future<List<PaymentNotification>> pending() async => [...queue];

  @override
  Future<void> acknowledge(List<PaymentNotification> saved) async =>
      queue.removeWhere(saved.contains);

  @override
  Stream<void> get changes => _changes.stream;
}

/// Stand-in for the phone's notifications.
class FakeNotifier implements LocalNotifier {
  /// Whether the system allows notifications.
  bool allowed = false;

  /// Whether the permission prompt is accepted.
  bool grant = true;

  /// Makes every call fail, like a phone with a broken alarm service.
  bool broken = false;

  /// Times the permission prompt showed.
  int asked = 0;

  /// Times the system's notification settings were opened.
  int settingsOpened = 0;

  /// Confirmations shown, with what a tap opens.
  final shown = <(SavedConfirmation, String)>[];

  /// The evenings scheduled now.
  List<DateTime> evenings = const [];

  /// The recap notifications scheduled now.
  List<RecapNotice> recaps = const [];

  /// Times the evenings were (re)scheduled.
  int planned = 0;

  void _check() {
    if (broken) throw StateError('broken');
  }

  @override
  bool get isSupported => true;

  @override
  Future<void> start(void Function(String payload) onTap) async => _check();

  @override
  Future<bool> isAllowed() async {
    _check();
    return allowed;
  }

  @override
  Future<bool> requestPermission() async {
    asked++;
    return allowed = allowed || grant;
  }

  @override
  Future<void> openSettings() async => settingsOpened++;

  @override
  Future<void> showSaved(SavedConfirmation confirmation, String payload) async {
    _check();
    shown.add((confirmation, payload));
  }

  @override
  Future<void> scheduleEvenings(List<DateTime> times, String payload) async {
    _check();
    planned++;
    evenings = times;
  }

  @override
  Future<void> scheduleRecaps(List<RecapNotice> notices) async {
    _check();
    recaps = notices;
  }
}

/// Counts how often the wait before a confirmation was (re)started.
class FakeConfirmationTimer implements ConfirmationTimer {
  /// Times it was started or started over.
  int restarts = 0;

  @override
  Future<void> restart() async => restarts++;
}

/// In-memory stand-in for Android's record of when payment apps were open.
class FakeUsageSource implements UsageSource {
  /// Whether the user allowed Usage access.
  bool access = false;

  /// Payment apps coming and going.
  final log = <UsageEvent>[];

  /// Times the app opened Usage access.
  int settingsOpened = 0;

  /// Records [packageName] open from [start] to [end].
  void open(String packageName, DateTime start, DateTime end) => log.addAll([
    UsageEvent(packageName: packageName, start: true, time: start),
    UsageEvent(packageName: packageName, start: false, time: end),
  ]);

  @override
  bool get isSupported => true;

  @override
  Future<bool> hasAccess() async => access;

  @override
  Future<void> openAccessSettings() async => settingsOpened++;

  @override
  Future<List<UsageEvent>> events({required DateTime since}) async => [...log];
}

/// In-memory stand-in for the phone's SMS.
class FakeSmsSource implements SmsSource {
  /// Messages "in the inbox".
  final inbox = <SmsMessage>[];

  /// Whether the permission prompt is accepted.
  bool grant = true;
  bool _granted = false;

  final _incoming = StreamController<SmsMessage>.broadcast();

  /// Simulates a new SMS arriving while the app is open.
  void receive(SmsMessage m) => _incoming.add(m);

  @override
  bool get isSupported => true;

  @override
  Future<bool> hasPermission() async => _granted;

  @override
  Future<bool> requestPermission() async => _granted = grant;

  /// Times the app sent the user to system settings.
  int settingsOpened = 0;

  /// Simulates the user granting SMS by hand in system settings.
  void grantInSettings() => _granted = true;

  @override
  Future<void> openAppSettings() async => settingsOpened++;

  @override
  Future<List<SmsMessage>> readInbox({
    required DateTime since,
    int limit = 5000,
  }) async => inbox.where((m) => m.received.isAfter(since)).toList();

  @override
  Stream<SmsMessage> get incoming => _incoming.stream;
}

/// Builds loaded stores seeded with [transactions] and [prefs]; the time is
/// [testNow] unless [now] says otherwise.
Future<TestStores> makeStores({
  List<Transaction> transactions = const [],
  Map<String, Object> prefs = const {},
  DateTime? now,
}) async {
  // Tests start past the first-run welcome and tour unless they say so.
  SharedPreferences.setMockInitialValues({
    'onboarding_done': true,
    'tour_done': true,
    'quests_hidden': true,
    // Balances watched from the start of time, unless a test says otherwise.
    'balance_watch_since_ms': 0,
    // What's still off was just explained, unless a test is about that.
    'permission_prompt_ms': testNow.millisecondsSinceEpoch,
    // Features are unlocked too, unless a test is about locking them.
    'unlocks': [for (final u in Unlock.values) u.name],
    ...prefs,
  });
  final categories = CategoryStore(InMemoryCategoryRepository());
  await categories.load();
  final store = TransactionStore(
    repository: InMemoryTransactionRepository(transactions),
    clock: () => now ?? testNow,
    categories: categories,
  );
  await store.load();
  return TestStores(store, await SettingsStore.load(), FakeSmsSource());
}

/// Wraps [home] in a CupertinoApp with both scopes, like the real app.
Widget wrapApp(TestStores stores, Widget home, {CupertinoThemeData? theme}) {
  return SettingsScope(
    settings: stores.settings,
    child: AppScope(
      store: stores.store,
      child: CategoryScope(
        store: stores.categories,
        child: SmsScope(
          sync: stores.sms,
          child: NotificationScope(
            sync: stores.notifications,
            child: UsageScope(
              watch: stores.usage,
              child: ReminderScope(
                reminders: stores.reminders,
                child: CupertinoApp(
                  theme: theme,
                  builder: (context, child) => ThemeReveal(child: child!),
                  home: home,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
