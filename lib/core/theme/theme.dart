import 'package:flutter/cupertino.dart';

import 'colors.dart';
import 'spacing.dart';
import 'text_styles.dart';

export 'colors.dart';
export 'glass.dart';
export 'illustration_colors.dart';
export 'spacing.dart';
export 'text_styles.dart';

/// Builds the app-wide [CupertinoThemeData].
///
/// Pass [brightness] to force light or dark; leave it null to follow the
/// phone's setting. Pass [fontFamily] to use a bundled font everywhere
/// (lists, buttons, nav bars); null keeps the system font (SF Pro on iPhone,
/// Roboto on Android). With [savvoFontFamily], large page titles are set in
/// [savvoDisplayFamily], like every other heading.
CupertinoThemeData buildSavvoTheme({
  Brightness? brightness,
  String? fontFamily,
}) {
  final base = CupertinoTextThemeData(
    primaryColor: SavvoColors.deepMint,
    textStyle: SavvoText.body,
    // Cupertino's own bar styles don't inherit, and the large title morphs
    // into one of them (the back label) when a page opens.
    navLargeTitleTextStyle: SavvoText.largeTitle.copyWith(
      inherit: false,
      decoration: TextDecoration.none,
    ),
  );
  TextStyle f(TextStyle s) =>
      fontFamily == null ? s : s.copyWith(fontFamily: fontFamily);
  // Page titles are headings: Tenor Sans, unless the user picked System.
  final largeTitle = fontFamily == savvoFontFamily
      ? base.navLargeTitleTextStyle
      : base.navLargeTitleTextStyle.inSystemFont();

  return CupertinoThemeData(
    brightness: brightness,
    primaryColor: SavvoColors.deepMint,
    primaryContrastingColor: SavvoColors.onAccent,
    scaffoldBackgroundColor: SavvoColors.background,
    barBackgroundColor: SavvoColors.background,
    textTheme: fontFamily == null
        ? base.copyWith(navLargeTitleTextStyle: largeTitle)
        : CupertinoTextThemeData(
            primaryColor: SavvoColors.deepMint,
            textStyle: f(base.textStyle),
            actionTextStyle: f(base.actionTextStyle),
            actionSmallTextStyle: f(base.actionSmallTextStyle),
            tabLabelTextStyle: f(base.tabLabelTextStyle),
            navTitleTextStyle: f(base.navTitleTextStyle),
            navLargeTitleTextStyle: largeTitle,
            navActionTextStyle: f(base.navActionTextStyle),
            pickerTextStyle: f(base.pickerTextStyle),
            dateTimePickerTextStyle: f(base.dateTimePickerTextStyle),
          ),
  );
}

/// Look of every text field: a quiet fill and no border. Fields resolve the
/// colour for dark mode themselves.
const savvoFieldDecoration = BoxDecoration(
  color: SavvoColors.card,
  borderRadius: BorderRadius.all(Radius.circular(SavvoRadius.sm)),
);
