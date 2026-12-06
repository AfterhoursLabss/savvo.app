import 'package:flutter/widgets.dart';

/// Marks the widgets the product tour points at. Each key is attached once
/// (with `KeyedSubtree`) where the widget is built.
abstract final class TourKeys {
  /// Home's month card (spent, budget ring, money in / out).
  static final summary = GlobalKey(debugLabel: 'tour-summary');

  /// Home's income card.
  static final income = GlobalKey(debugLabel: 'tour-income');

  /// Home's "Savvo noticed" cards.
  static final nudges = GlobalKey(debugLabel: 'tour-nudges');

  /// The floating tab bar; tour steps point at its slots.
  static final tabBar = GlobalKey(debugLabel: 'tour-tab-bar');
}
