import 'package:flutter/services.dart';

/// Bank SMS in the phone's inbox (Android). Works in the app and in its
/// background task.
abstract final class SmsInbox {
  static const _channel = MethodChannel('com.oxvishall.savvo/sms_inbox');

  /// Whether Android lets Savvo read SMS.
  static Future<bool> hasPermission() async =>
      await _channel.invokeMethod<bool>('hasPermission') ?? false;

  /// SMS from business senders received after [sinceMillis] (Unix time),
  /// newest first, as `{sender, body, received}`. At most [limit].
  static Future<List<Map<Object?, Object?>>> read({
    required int sinceMillis,
    required int limit,
  }) async =>
      await _channel.invokeListMethod<Map<Object?, Object?>>('read', {
        'sinceMillis': sinceMillis,
        'limit': limit,
      }) ??
      const [];
}
