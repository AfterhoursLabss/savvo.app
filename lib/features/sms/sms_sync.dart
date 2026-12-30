import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../data/models/transaction.dart';
import '../../data/settings_store.dart';
import '../../data/transaction_store.dart';
import 'sms_importer.dart';
import 'sms_source.dart';

/// Keeps payments in sync with bank SMS once the user turns it on.
///
/// - **Turning on** asks for permission, then imports the last 6 months.
/// - **On launch and whenever the app returns to the foreground** it imports
///   SMS since the last scan (with a day of overlap; duplicates are skipped).
/// - **While the app is open** new bank SMS are logged instantly and
///   reported through [onNewPayments] (the app shows a toast).
///
/// With Savvo closed, a background task logs new SMS a little later when the
/// "saved" notification is on (see `confirmSavedPayments`).
class SmsSync extends ChangeNotifier with WidgetsBindingObserver {
  /// Creates the sync service.
  SmsSync({
    required this.store,
    required this.settings,
    required this.source,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Payments.
  final TransactionStore store;

  /// Where "enabled" and the last scan time are kept.
  final SettingsStore settings;

  /// The phone's SMS.
  final SmsSource source;

  final DateTime Function() _clock;
  late final _importer = SmsImporter(store, deleted: () => settings.deletedSms);
  StreamSubscription<SmsMessage>? _live;
  bool _busy = false;
  bool _permitted = false;
  bool _waitingForSettings = false;
  SmsImportResult? _pendingReport;

  /// Called with payments logged from SMS that arrived while the app was
  /// open.
  void Function(List<Transaction> added)? onNewPayments;

  /// Called with every payment a live SMS saved, also one merged with a
  /// payment app's earlier alert (the "saved" notification).
  void Function(List<Transaction> saved)? onSaved;

  /// How far back the first import reaches.
  static const firstImport = Duration(days: 183);

  /// True on Android.
  bool get isSupported => source.isSupported;

  /// True when the user turned SMS reading on.
  bool get isEnabled => settings.smsEnabled;

  /// True when SMS is on and Android still allows it (it can be taken back
  /// in system settings). Checked at launch, on resume and by
  /// [refreshAccess].
  bool get hasAccess => isEnabled && _permitted;

  /// Re-checks the SMS permission.
  Future<void> refreshAccess() async {
    if (!isSupported) return;
    final permitted = await source.hasPermission();
    if (permitted == _permitted) return;
    _permitted = permitted;
    notifyListeners();
  }

  /// True while an import is running.
  bool get isBusy => _busy;

  /// The result of turning SMS on after the user granted permission in
  /// system settings, waiting to be shown once. Reading it clears it.
  SmsImportResult? takePendingReport() {
    final r = _pendingReport;
    _pendingReport = null;
    return r;
  }

  /// Sends the user to Savvo's App info page to grant SMS by hand (needed
  /// when Android blocks the prompt for apps installed from a file). When
  /// they come back with permission, SMS is turned on automatically.
  Future<void> openSettingsToGrant() async {
    _waitingForSettings = true;
    await source.openAppSettings();
  }

  Future<void> _finishEnableAfterSettings() async {
    _waitingForSettings = false;
    if (!await source.hasPermission()) return;
    _permitted = true;
    await settings.setSmsEnabled(true);
    _listen();
    _pendingReport = await syncNow(full: true);
    notifyListeners();
  }

  /// Starts syncing if the user turned it on earlier. Call once at launch.
  Future<void> start() async {
    WidgetsBinding.instance.addObserver(this);
    if (!isEnabled || !isSupported) return;
    await refreshAccess();
    if (!_permitted) return;
    _listen();
    await syncNow();
  }

  /// Asks for permission and does the first import. Returns null if the
  /// user said no.
  Future<SmsImportResult?> enable() async {
    if (!isSupported) return null;
    if (!await source.requestPermission()) return null;
    _permitted = true;
    await settings.setSmsEnabled(true);
    _listen();
    notifyListeners();
    return syncNow(full: true);
  }

  /// Stops reading SMS. Payments already logged stay.
  Future<void> disable() async {
    await settings.setSmsEnabled(false);
    await _live?.cancel();
    _live = null;
    notifyListeners();
  }

  /// Imports SMS since the last scan (or the last 6 months when [full]).
  Future<SmsImportResult?> syncNow({bool full = false}) async {
    if (_busy || !isEnabled) return null;
    _busy = true;
    notifyListeners();
    try {
      final now = _clock();
      final last = settings.lastSmsScan;
      final older = full || last == null;
      final since = older
          ? now.subtract(firstImport)
          : last.subtract(const Duration(days: 1));
      final messages = await source.readInbox(since: since);
      final result = await _importer.import(messages, older: older);
      if (result.matchedTyped > 0) await settings.markAddedByHand();
      await settings.setLastSmsScan(now);
      return result;
    } on Object catch (e) {
      debugPrint('SMS sync failed: $e');
      return null;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  void _listen() {
    _live ??= source.incoming.listen((sms) async {
      final result = await _importer.import([sms]);
      if (result.added.isNotEmpty) onNewPayments?.call(result.added);
      if (result.saved.isNotEmpty) onSaved?.call(result.saved);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (_waitingForSettings) {
      _finishEnableAfterSettings();
    } else if (isEnabled) {
      _catchUp();
    }
  }

  /// Reads payments the background task saved, then any SMS since.
  Future<void> _catchUp() async {
    if (await settings.takeSavedInBackground()) await store.load();
    refreshAccess();
    await syncNow();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _live?.cancel();
    super.dispose();
  }
}

/// Exposes [SmsSync] to the widget tree.
class SmsScope extends InheritedNotifier<SmsSync> {
  /// Wraps [child].
  const SmsScope({super.key, required SmsSync sync, required super.child})
    : super(notifier: sync);

  /// The nearest sync service, subscribing to its changes.
  static SmsSync of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SmsScope>()!.notifier!;

  /// The nearest sync service without subscribing (for callbacks).
  static SmsSync read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<SmsScope>()!.notifier!;
}
