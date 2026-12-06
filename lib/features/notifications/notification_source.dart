import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/services.dart';

import 'notification_parser.dart';

/// Where payment app notifications come from. The app uses
/// [PlatformNotificationSource] (Android); tests pass a fake.
abstract interface class NotificationSource {
  /// True on Android. iPhone apps can't read other apps' notifications.
  bool get isSupported;

  /// Whether the user turned Savvo on in Notification access.
  Future<bool> hasAccess();

  /// Opens the system Notification access screen.
  Future<void> openAccessSettings();

  /// Queued notifications, oldest first. They stay queued until
  /// [acknowledge], so nothing is lost if saving them fails.
  Future<List<PaymentNotification>> pending();

  /// Removes [saved] (returned by [pending], now saved) from the queue.
  Future<void> acknowledge(List<PaymentNotification> saved);

  /// Fires when a new one is queued while the app is running.
  Stream<void> get changes;
}

/// Talks to `NotificationBridge.kt` over platform channels.
class PlatformNotificationSource implements NotificationSource {
  static const _methods = MethodChannel('com.oxvishall.savvo/notifications');
  static const _events = EventChannel(
    'com.oxvishall.savvo/notification_events',
  );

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
  Future<void> acknowledge(List<PaymentNotification> saved) async {
    if (isSupported && saved.isNotEmpty) {
      await _methods.invokeMethod<bool>('ack', {
        'ids': [for (final n in saved) n.queueId],
      });
    }
  }

  @override
  Future<List<PaymentNotification>> pending() async {
    if (!isSupported) return const [];
    final raw = await _methods.invokeListMethod<Map<Object?, Object?>>(
      'pending',
    );
    return [
      for (final m in raw ?? const <Map<Object?, Object?>>[])
        PaymentNotification(
          queueId: m['id']! as String,
          packageName: m['package']! as String,
          key: m['key']! as String,
          title: m['title']! as String,
          text: m['text']! as String,
          posted: DateTime.fromMillisecondsSinceEpoch(
            (m['posted']! as num).toInt(),
          ),
        ),
    ];
  }

  @override
  Stream<void> get changes =>
      isSupported ? _events.receiveBroadcastStream() : const Stream.empty();
}
