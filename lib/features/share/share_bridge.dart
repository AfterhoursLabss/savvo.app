import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// An app on this phone a card can go straight to.
class ShareTarget {
  /// Creates a target.
  const ShareTarget({
    required this.id,
    required this.label,
    required this.icon,
  });

  /// "whatsapp", "instagram", "x"…
  final String id;

  /// The app's own name.
  final String label;

  /// The app's own icon, a PNG.
  final Uint8List icon;

  /// Whether it throws away text sent along with a picture. It's copied
  /// instead, to be pasted.
  bool get dropsText => id == 'instagram' || id == 'facebook';
}

/// The phone's side of sharing a card: which of the usual apps are there,
/// opening one with the card, and saving it to the pictures. Android only;
/// elsewhere there are no targets and the system's share sheet does it all.
class ShareBridge {
  /// Creates the bridge.
  const ShareBridge();

  static const _channel = MethodChannel('com.oxvishall.savvo/share');

  /// What the share screen can offer. Never throws: without an answer it's
  /// just the share sheet.
  Future<({List<ShareTarget> targets, bool canSave})> options() async {
    const none = (targets: <ShareTarget>[], canSave: false);
    if (defaultTargetPlatform != TargetPlatform.android) return none;
    try {
      final map = await _channel.invokeMapMethod<String, Object?>('targets');
      if (map == null) return none;
      return (
        targets: [
          for (final app
              in (map['apps'] as List? ?? const [])
                  .cast<Map<Object?, Object?>>())
            ShareTarget(
              id: app['id'] as String,
              label: app['label'] as String,
              icon: app['icon'] as Uint8List,
            ),
        ],
        canSave: map['canSave'] as bool? ?? false,
      );
    } on PlatformException {
      return none;
    } on MissingPluginException {
      return none;
    }
  }

  /// Opens [target] with the picture and [text]. False when it wouldn't.
  Future<bool> send(
    ShareTarget target, {
    required Uint8List png,
    required String name,
    required String text,
  }) =>
      _ask('send', {'app': target.id, 'png': png, 'name': name, 'text': text});

  /// Saves the picture to the phone's pictures. False when it couldn't.
  Future<bool> save({required Uint8List png, required String name}) =>
      _ask('save', {'png': png, 'name': name});

  Future<bool> _ask(String method, Map<String, Object> arguments) async {
    try {
      return await _channel.invokeMethod<bool>(method, arguments) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
