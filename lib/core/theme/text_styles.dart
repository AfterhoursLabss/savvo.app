import 'package:flutter/cupertino.dart';

import 'colors.dart';

/// Text styles from the design system: large title 34, title 22, body 17,
/// secondary 15, caption 13.
///
/// No `fontFamily` is set, so iPhone uses SF Pro (system font) and Android
/// uses its system font. Inter on Android is planned (see build plan).
/// Colours are dynamic; Cupertino `Text` resolves them against the current
/// brightness.
abstract final class SavvoText {
  /// Hero amount, e.g. this month's total. The biggest thing on screen.
  static const amountHero = TextStyle(
    fontSize: 44,
    fontWeight: FontWeight.w800,
    letterSpacing: -1,
    color: SavvoColors.ink,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// Large title (34).
  static const largeTitle = TextStyle(
    fontSize: 34,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.4,
    color: SavvoColors.ink,
  );

  /// Title (22).
  static const title = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: SavvoColors.ink,
  );

  /// Body (17).
  static const body = TextStyle(fontSize: 17, color: SavvoColors.ink);

  /// Body, emphasised: amounts inside list rows.
  static const bodyStrong = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    color: SavvoColors.ink,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// Secondary (15): subtitles, labels.
  static const secondary = TextStyle(
    fontSize: 15,
    color: SavvoColors.inkSecondary,
  );

  /// Caption (13): dates, small hints.
  static const caption = TextStyle(
    fontSize: 13,
    color: SavvoColors.inkSecondary,
  );

  /// Label under tab bar icons. Colour is set by the tab bar.
  static const tabLabel = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
  );

  /// Uppercase section header above grouped lists.
  static const sectionHeader = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.3,
    color: SavvoColors.inkSecondary,
  );
}

/// Resolves dynamic colours in a [TextStyle] for the current brightness.
///
/// Plain [Text] does not resolve [CupertinoDynamicColor]s, so a dark-mode
/// screen would paint light-mode ink (near black on black). Always use
/// `SavvoText.x.resolve(context)` (after any `copyWith`) in widgets.
extension ResolveTextStyle on TextStyle {
  /// Returns this style with its colour resolved against [context].
  TextStyle resolve(BuildContext context) {
    final c = color;
    if (c is! CupertinoDynamicColor) return this;
    return copyWith(color: c.resolveFrom(context));
  }
}
