import 'dart:io' show Platform;

import 'package:flutter/services.dart';

/// A payment app coming to the front ([start]) or going away.
class UsageEvent {
  /// Creates an event.
  const UsageEvent({
    required this.packageName,
    required this.start,
    required this.time,
  });

  /// Android package of the payment app.
  final String packageName;

  /// True when it came to the front, false when it went away.
  final bool start;

  /// When.
  final DateTime time;
}

/// When payment apps were open. The app uses [PlatformUsageSource]
/// (Android); tests pass a fake.
abstract interface class UsageSource {
  /// True on Android.
  bool get isSupported;

  /// Whether the user turned Savvo on in Usage access.
  Future<bool> hasAccess();

  /// Opens the system Usage access screen.
  Future<void> openAccessSettings();

  /// Allowlisted payment apps coming and going since [since], oldest first.
  Future<List<UsageEvent>> events({required DateTime since});
}

/// Talks to `UsageBridge.kt` over a platform channel.
class PlatformUsageSource implements UsageSource {
  static const _methods = MethodChannel('com.oxvishall.savvo/usage');

  @override
  bool get isSupported => Platform.isAndroid;

  @override
  Future<bool> hasAccess() async =>
      isSupported && (await _methods.invokeMethod<bool>('hasAccess') ?? false);

  @override
  Future<void> openAccessSettings() async {
    if (isSupported) await _methods.invokeMethod<bool>('openAccessSettings');
  }

  @override
  Future<List<UsageEvent>> events({required DateTime since}) async {
    if (!isSupported) return const [];
    final raw = await _methods.invokeListMethod<Map<Object?, Object?>>(
      'events',
      {'since': since.millisecondsSinceEpoch},
    );
    return [
      for (final m in raw ?? const <Map<Object?, Object?>>[])
        UsageEvent(
          packageName: m['package']! as String,
          start: m['type'] == 'start',
          time: DateTime.fromMillisecondsSinceEpoch(
            (m['time']! as num).toInt(),
          ),
        ),
    ];
  }
}
