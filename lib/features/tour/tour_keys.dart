import 'package:flutter/widgets.dart';

/// Marks the widgets the product tour points at. Each key is attached once
/// (with `KeyedSubtree`) where the widget is built.
abstract final class TourKeys {
  /// Home's skyline (spending by day).
  static final summary = GlobalKey(debugLabel: 'tour-summary');

  /// What's left of the income, on Home.
  static final income = GlobalKey(debugLabel: 'tour-income');

  /// Home's "Savvo noticed".
  static final nudges = GlobalKey(debugLabel: 'tour-nudges');

  /// The row of tabs in the tab bar; tour steps point at its slots.
  static final tabBar = GlobalKey(debugLabel: 'tour-tab-bar');
}
