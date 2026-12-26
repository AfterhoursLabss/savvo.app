import 'package:flutter/widgets.dart';

/// Where the loading screen's picture ends up on Home. Attached once each.
abstract final class LaunchKeys {
  /// The logo in the corner of Home's skyline. (The skyline itself is
  /// `TourKeys.summary`.)
  static final logo = GlobalKey(debugLabel: 'launch-logo');
}
