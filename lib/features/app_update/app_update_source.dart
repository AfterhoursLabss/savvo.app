import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// How Google Play's update window ended.
enum AppUpdateOutcome {
  /// Installed (Play normally restarts the app before this is seen).
  updated,

  /// The user closed the window.
  canceled,

  /// Play couldn't update (no connection, not enough space…).
  failed,
}

/// Newer versions of the app. The app uses [PlatformAppUpdateSource]
/// (Google Play); tests pass a fake.
abstract interface class AppUpdateSource {
  /// Whether a newer version can be installed now. False when it can't be
  /// told (offline, not installed from Google Play, iPhone).
  Future<bool> isAvailable();

  /// Opens the full-screen update window and waits for it to close.
  Future<AppUpdateOutcome> update();
}

/// Talks to `AppUpdateBridge.kt` over a platform channel.
class PlatformAppUpdateSource implements AppUpdateSource {
  static const _methods = MethodChannel('com.oxvishall.savvo/app_update');

  @override
  Future<bool> isAvailable() async {
    if (!Platform.isAndroid) return false;
    try {
      return await _methods.invokeMethod<bool>('check') ?? false;
    } on Object catch (e) {
      debugPrint('Update check failed: $e');
      return false;
    }
  }

  @override
  Future<AppUpdateOutcome> update() async {
    try {
      final outcome = await _methods.invokeMethod<String>('update');
      return AppUpdateOutcome.values.asNameMap()[outcome] ??
          AppUpdateOutcome.failed;
    } on Object catch (e) {
      debugPrint('Update failed: $e');
      return AppUpdateOutcome.failed;
    }
  }
}
