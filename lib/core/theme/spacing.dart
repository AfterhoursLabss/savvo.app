/// 8-point spacing grid. Use these instead of raw numbers in padding and gaps.
abstract final class SavvoSpacing {
  /// 4: hairline gaps inside a row (icon to label).
  static const double xxs = 4;

  /// 8
  static const double xs = 8;

  /// 12: between title and subtitle blocks.
  static const double sm = 12;

  /// 16: default side margin and card padding.
  static const double md = 16;

  /// 20: wide side margin.
  static const double lg = 20;

  /// 24: between sections.
  static const double xl = 24;

  /// 32: large breathing room (empty states, hero numbers).
  static const double xxl = 32;

  /// Minimum tap target edge, per iOS guidelines.
  static const double minTapTarget = 44;
}

/// Fixed sizes of small recurring elements.
abstract final class SavvoSize {
  /// Round icon badge on cards (income, missing amount).
  static const double badge = 36;

  /// Icon inside a [badge].
  static const double badgeIcon = 18;
}

/// Corner radii.
abstract final class SavvoRadius {
  /// Small elements: category tiles, chips.
  static const double sm = 10;

  /// Cards.
  static const double card = 14;

  /// Bottom sheets.
  static const double sheet = 16;

  /// Fully rounded buttons and pills.
  static const double pill = 999;
}
