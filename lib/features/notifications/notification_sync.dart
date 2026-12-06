import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../data/models/transaction.dart';
import '../../data/transaction_store.dart';
import 'notification_importer.dart';
import 'notification_source.dart';

/// Logs payments from payment app notifications (Android) once the user
/// turns Savvo on in the system's Notification access screen.
///
/// Android queues allowlisted payment notifications even while Savvo is
/// closed; they are logged at launch, whenever the app returns to the
/// foreground, and instantly while it is open (reported through
/// [onNewPayments]). There is no in-app switch: access is the switch.
class NotificationSync extends ChangeNotifier with WidgetsBindingObserver {
  /// Creates the sync service.
  NotificationSync({required this.store, required this.source});

  /// Payments.
  final TransactionStore store;

  /// The phone's payment notifications.
  final NotificationSource source;

  late final _importer = NotificationImporter(store);
  StreamSubscription<void>? _live;
  bool _hasAccess = false;
  bool _draining = false;

  /// Set when a drain was asked for while one was running: run again
  /// after it, so that alert isn't left waiting for the next resume.
  ({bool live})? _again;

  /// Called with payments logged from notifications that arrived while the
  /// app was open.
  void Function(List<Transaction> added)? onNewPayments;

  /// True on Android.
  bool get isSupported => source.isSupported;

  /// True when Savvo may read payment notifications.
  bool get hasAccess => _hasAccess;

  /// Checks access and logs what was queued. Call once at launch.
  Future<void> start() async {
    WidgetsBinding.instance.addObserver(this);
    await refresh();
  }

  /// Re-checks access (the user may have changed it in system settings),
  /// then logs queued notifications.
  Future<void> refresh() async {
    if (!isSupported) return;
    final had = _hasAccess;
    _hasAccess = await source.hasAccess();
    if (_hasAccess) {
      _live ??= source.changes.listen((_) => drain(live: true));
      await drain();
    } else {
      await _live?.cancel();
      _live = null;
    }
    if (had != _hasAccess) notifyListeners();
  }

  /// Sends the user to Notification access; access is picked up when they
  /// come back.
  Future<void> openAccessSettings() => source.openAccessSettings();

  /// Logs queued notifications. [live] ones are reported to
  /// [onNewPayments]. Asked for while one is running, it runs again right
  /// after.
  Future<NotificationImportResult?> drain({bool live = false}) async {
    if (_draining) {
      _again = (live: live || (_again?.live ?? false));
      return null;
    }
    _draining = true;
    try {
      final pending = await source.pending();
      if (pending.isEmpty) return null;
      final result = await _importer.import(pending);
      // Only now, with the payments saved, leave the queue. If the import
      // threw, they stay queued for the next try.
      await source.acknowledge(pending);
      if (live && result.added.isNotEmpty) onNewPayments?.call(result.added);
      return result;
    } on Object catch (e) {
      debugPrint('Notification sync failed: $e');
      return null;
    } finally {
      _draining = false;
      final again = _again;
      _again = null;
      if (again != null) unawaited(drain(live: again.live));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _live?.cancel();
    super.dispose();
  }
}

/// Exposes [NotificationSync] to the widget tree.
class NotificationScope extends InheritedNotifier<NotificationSync> {
  /// Wraps [child].
  const NotificationScope({
    super.key,
    required NotificationSync sync,
    required super.child,
  }) : super(notifier: sync);

  /// The nearest sync service, subscribing to its changes.
  static NotificationSync of(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<NotificationScope>()!
      .notifier!;

  /// The nearest sync service without subscribing (for callbacks).
  static NotificationSync read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<NotificationScope>()!.notifier!;
}
