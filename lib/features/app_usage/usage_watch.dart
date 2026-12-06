import 'package:flutter/widgets.dart';

import 'app_sessions.dart';
import 'usage_source.dart';

/// Keeps the last day's payment app [sessions] (Android, once the user
/// turns Savvo on in Usage access), read at launch and whenever the app
/// comes back to the front. Home asks about the ones with no payment
/// logged ([findUnloggedSessions]). Nothing runs in the background.
class UsageWatch extends ChangeNotifier with WidgetsBindingObserver {
  /// Creates the watcher.
  UsageWatch({required this.source, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  /// When payment apps were open.
  final UsageSource source;

  final DateTime Function() _clock;
  bool _hasAccess = false;
  List<AppSession> _sessions = const [];

  /// How far back sessions are read.
  static const lookback = Duration(hours: 24);

  /// True on Android.
  bool get isSupported => source.isSupported;

  /// True when Savvo may see when payment apps were open.
  bool get hasAccess => _hasAccess;

  /// Payment app sessions in the last [lookback], oldest first.
  List<AppSession> get sessions => _sessions;

  /// Reads access and sessions. Call once at launch.
  Future<void> start() async {
    WidgetsBinding.instance.addObserver(this);
    await refresh();
  }

  /// Re-reads access (it changes in system settings) and sessions.
  Future<void> refresh() async {
    if (!isSupported) return;
    try {
      final access = await source.hasAccess();
      final sessions = access
          ? buildSessions(
              // A little extra, so a session that began before the window
              // still has its start.
              await source.events(
                since: _clock().subtract(lookback + const Duration(hours: 1)),
              ),
            )
          : const <AppSession>[];
      if (access == _hasAccess && _same(sessions, _sessions)) return;
      _hasAccess = access;
      _sessions = sessions;
      notifyListeners();
    } on Object catch (e) {
      debugPrint('Usage read failed: $e');
    }
  }

  static bool _same(List<AppSession> a, List<AppSession> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Sends the user to Usage access; picked up when they come back.
  Future<void> openAccessSettings() => source.openAccessSettings();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

/// Exposes [UsageWatch] to the widget tree.
class UsageScope extends InheritedNotifier<UsageWatch> {
  /// Wraps [child].
  const UsageScope({super.key, required UsageWatch watch, required super.child})
    : super(notifier: watch);

  /// The nearest watcher, subscribing to its changes.
  static UsageWatch of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<UsageScope>()!.notifier!;

  /// The nearest watcher without subscribing (for callbacks).
  static UsageWatch read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<UsageScope>()!.notifier!;
}
