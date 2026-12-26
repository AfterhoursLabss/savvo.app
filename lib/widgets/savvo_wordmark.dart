import 'package:flutter/cupertino.dart';

import '../core/theme/theme.dart';

/// The "savvo" wordmark with what the app is beside it, after a thin rule:
/// `savvo | UPI expense tracker`. Same lockup as
/// `branding/export/logo-lockup.png`, so the name never appears without
/// saying what Savvo does. It is the logo, so it keeps its own lettering
/// (Tenor Sans) and size whatever text style and size the phone uses.
class SavvoWordmark extends StatelessWidget {
  /// Creates the lockup with "savvo" set at [size] points.
  const SavvoWordmark({
    super.key,
    this.size = 28,
    this.color,
    this.accent,
    this.stacked = false,
  });

  /// What sits beside the name, everywhere it appears.
  static const descriptor = 'UPI expense tracker';

  /// Font size of "savvo"; the descriptor and rule scale with it.
  final double size;

  /// Colour of "savvo". Defaults to [SavvoColors.ink].
  final Color? color;

  /// Colour of the rule and descriptor. Defaults to [SavvoColors.deepMint].
  final Color? accent;

  /// Puts the descriptor under the name instead of beside it, for the
  /// largest sizes.
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final ink =
        color ?? CupertinoDynamicColor.resolve(SavvoColors.ink, context);
    final tint =
        accent ?? CupertinoDynamicColor.resolve(SavvoColors.deepMint, context);
    final name = Text(
      'savvo',
      style: TextStyle(
        fontFamily: savvoDisplayFamily,
        fontSize: size,
        letterSpacing: -0.01 * size,
        height: 1,
        color: ink,
      ),
    );
    TextStyle small(double scale) => TextStyle(
      fontFamily: savvoFontFamily,
      fontSize: size * scale,
      fontWeight: FontWeight.w600,
      height: 1.14,
      color: tint,
    );
    return MediaQuery.withNoTextScaling(
      child: Semantics(
        label: 'savvo, $descriptor',
        excludeSemantics: true,
        child: stacked
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  name,
                  SizedBox(height: size * 0.08),
                  Text(descriptor, style: small(0.17)),
                ],
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  name,
                  SizedBox(width: size * 0.26),
                  // Lines up with the letters, which sit low in their box.
                  Padding(
                    padding: EdgeInsets.only(top: size * 0.1),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: size >= 40 ? 1.5 : 1.2,
                          height: size * 0.78,
                          color: tint,
                        ),
                        SizedBox(width: size * 0.22),
                        // Two short lines, so the lockup stays compact.
                        Text('UPI expense\ntracker', style: small(0.33)),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
