import 'package:flutter/foundation.dart';

/// Lets code outside the tab shell ask it to show a tab (e.g. an unlock's
/// "Try it" opening Insights).
abstract final class ShellTabs {
  /// Index of the Activity tab.
  static const activity = 1;

  /// Index of the Insights tab.
  static const insights = 2;

  /// The last requested tab; the shell listens and switches.
  static final requests = ValueNotifier<int?>(null);

  /// Asks the shell to show [tab].
  static void show(int tab) {
    requests.value = null; // so asking for the same tab twice still fires
    requests.value = tab;
  }
}
