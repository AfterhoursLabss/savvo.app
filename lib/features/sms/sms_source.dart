import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:savvo_sms/savvo_sms.dart';

import 'sms_importer.dart';

/// Where SMS come from. The app uses [PlatformSmsSource] (Android); tests
/// pass a fake.
abstract interface class SmsSource {
  /// Whether this phone can read SMS at all (Android only; iPhone uses a
  /// Shortcut instead, in a later step).
  bool get isSupported;

  /// Whether SMS permission is granted.
  Future<bool> hasPermission();

  /// Shows the system permission prompt; true if granted.
  Future<bool> requestPermission();

  /// Opens the app's system settings page (App info), where the user can
  /// allow restricted settings and grant SMS by hand.
  Future<void> openAppSettings();

  /// Business-sender SMS received after [since], newest first.
  Future<List<SmsMessage>> readInbox({required DateTime since, int limit});

  /// New SMS while the app is running.
  Stream<SmsMessage> get incoming;
}

/// Reads the inbox through the `savvo_sms` plugin, which also works in the
/// background task, and talks to `SmsBridge.kt` for what needs the app's
/// screen (the permission prompt, live SMS).
class PlatformSmsSource implements SmsSource {
  static const _methods = MethodChannel('com.oxvishall.savvo/sms');
  static const _events = EventChannel('com.oxvishall.savvo/sms_events');

  @override
  bool get isSupported => Platform.isAndroid;

  @override
  Future<bool> hasPermission() async =>
      isSupported && await SmsInbox.hasPermission();

  @override
  Future<bool> requestPermission() async =>
      isSupported &&
      (await _methods.invokeMethod<bool>('requestPermission') ?? false);

  @override
  Future<void> openAppSettings() async {
    if (isSupported) await _methods.invokeMethod<bool>('openAppSettings');
  }

  @override
  Future<List<SmsMessage>> readInbox({
    required DateTime since,
    int limit = 5000,
  }) async {
    if (!isSupported) return const [];
    final raw = await SmsInbox.read(
      sinceMillis: since.millisecondsSinceEpoch,
      limit: limit,
    );
    return [for (final m in raw) _toMessage(m)];
  }

  @override
  Stream<SmsMessage> get incoming => isSupported
      ? _events.receiveBroadcastStream().map(
          (e) => _toMessage(e as Map<Object?, Object?>),
        )
      : const Stream.empty();

  static SmsMessage _toMessage(Map<Object?, Object?> m) => SmsMessage(
    sender: m['sender']! as String,
    body: m['body']! as String,
    received: DateTime.fromMillisecondsSinceEpoch(
      (m['received']! as num).toInt(),
    ),
  );
}
