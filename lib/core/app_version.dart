import 'package:flutter/services.dart';

/// The installed app's version, read from the platform (Android
/// versionName/versionCode, iOS CFBundleShortVersionString/CFBundleVersion),
/// which Flutter fills in from `version:` in pubspec.yaml. So Settings always
/// shows the real version and never needs editing.
abstract final class AppVersion {
  static const _channel = MethodChannel('com.oxvishall.savvo/app_info');
  static Future<String?>? _cached;

  /// "0.1.1 (2)", or null where the platform can't say (tests, desktop).
  static Future<String?> load() => _cached ??= _read();

  static Future<String?> _read() async {
    try {
      final info = await _channel.invokeMapMethod<String, String>('version');
      return format(name: info?['name'], build: info?['build']);
    } on Object {
      return null;
    }
  }

  /// "name (build)", just the name without a build, or null without a name.
  static String? format({String? name, String? build}) {
    if (name == null || name.isEmpty) return null;
    return build == null || build.isEmpty ? name : '$name ($build)';
  }
}
