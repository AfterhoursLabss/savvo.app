import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../data/settings_store.dart';
import '../../data/transaction_store.dart';
import 'widget_snapshot.dart';

/// Keeps the home screen widget's figures up to date: saves a new
/// [widgetSnapshot] when payments or the money month change, and when Savvo
/// is opened on a later day. The widget redraws itself when it changes.
class HomeWidgetSync with WidgetsBindingObserver {
  /// Creates the sync; call [start] once at launch.
  HomeWidgetSync({required this.store, required this.settings});

  /// Payments.
  final TransactionStore store;

  /// The money month, and where the snapshot is saved.
  final SettingsStore settings;

  Timer? _soon;

  /// Saves the snapshot now and whenever something in it may have changed.
  void start() {
    store.addListener(_later);
    settings.addListener(_later);
    WidgetsBinding.instance.addObserver(this);
    unawaited(save());
  }

  /// Saves the snapshot if it's different from the last one.
  Future<void> save() =>
      settings.saveWidgetSnapshot(widgetSnapshot(store, settings.cycle));

  /// An import changes the store many times in a row; one save is enough.
  void _later() {
    _soon?.cancel();
    _soon = Timer(const Duration(milliseconds: 300), save);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _later();
    // Don't leave with a save still waiting.
    if (state == AppLifecycleState.paused && (_soon?.isActive ?? false)) {
      _soon?.cancel();
      unawaited(save());
    }
  }

  /// Stops watching.
  void dispose() {
    _soon?.cancel();
    store.removeListener(_later);
    settings.removeListener(_later);
    WidgetsBinding.instance.removeObserver(this);
  }
}
