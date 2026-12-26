import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Where the widget stands on this phone.
typedef HomeWidgetState = ({
  /// Whether the home screen app lets Savvo offer its widget.
  bool canAdd,

  /// How many are on the home screen.
  int added,
});

/// Puts Savvo's widget on the phone's home screen.
abstract interface class HomeWidgetSource {
  /// Whether this phone can have the widget at all (Android).
  bool get isSupported;

  /// Where it stands now.
  Future<HomeWidgetState> state();

  /// Asks the home screen app to offer it, which then asks the user. False
  /// when it won't.
  Future<bool> add();
}

/// The real one, over `WidgetBridge.kt`.
class PlatformHomeWidget implements HomeWidgetSource {
  /// Creates it.
  const PlatformHomeWidget();

  static const _channel = MethodChannel('com.oxvishall.savvo/widget');

  @override
  bool get isSupported => defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<HomeWidgetState> state() async {
    try {
      final s = await _channel.invokeMapMethod<String, Object>('state');
      return (
        canAdd: s?['canAdd'] as bool? ?? false,
        added: s?['added'] as int? ?? 0,
      );
    } on Object {
      return (canAdd: false, added: 0);
    }
  }

  @override
  Future<bool> add() async {
    try {
      return await _channel.invokeMethod<bool>('add') ?? false;
    } on Object {
      return false;
    }
  }
}
