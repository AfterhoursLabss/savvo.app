import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';

import '../../data/models/category.dart';

/// Opens Quick add when Savvo is launched from its Android home screen
/// widget (`QuickAddWidget.kt`, over the `com.oxvishall.savvo/launch` channel). Each
/// widget button names a category; "" means no category.
///
/// [start] runs at launch so no tap is missed; a tap that comes before the
/// tab shell is showing (during onboarding) waits until the shell calls
/// [listen].
abstract final class QuickAddLaunches {
  static const _channel = MethodChannel('com.oxvishall.savvo/launch');
  static void Function(Category? category)? _open;
  static bool _waiting = false;
  static Category? _waitingCategory;
  static bool _started = false;

  /// Starts receiving widget taps. Call once at launch. Does nothing off
  /// Android.
  static Future<void> start() async {
    if (!Platform.isAndroid || _started) return;
    _started = true;
    Category? category(Object? id) =>
        id is String && id.isNotEmpty ? Category.byId(id) : null;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'quickAdd') deliver(category(call.arguments));
    });
    final pending = await _channel.invokeMethod<String>('takeQuickAdd');
    if (pending != null) deliver(category(pending));
  }

  /// Hands a widget tap to the shell, or keeps it until [listen].
  @visibleForTesting
  static void deliver(Category? category) {
    final open = _open;
    if (open != null) {
      open(category);
    } else {
      _waiting = true;
      _waitingCategory = category;
    }
  }

  /// Calls [open] for a tap that is waiting and every later one, until
  /// [stop].
  static void listen(void Function(Category? category) open) {
    _open = open;
    if (_waiting) {
      _waiting = false;
      open(_waitingCategory);
      _waitingCategory = null;
    }
  }

  /// Forgets the listener and any waiting tap (between tests).
  @visibleForTesting
  static void reset() {
    _open = null;
    _waiting = false;
    _waitingCategory = null;
  }

  /// Stops calling [open] (the shell went away); later taps wait again.
  static void stop(void Function(Category? category) open) {
    // ==, not identical: each tear-off of a method is a new closure.
    if (_open == open) _open = null;
  }
}
