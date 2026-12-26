import 'package:flutter/cupertino.dart';

import '../core/theme/theme.dart';

/// The "savvo" wordmark with what the app is beside it, after a thin rule:
/// `savvo | UPI expense tracker`. Same lockup as
/// `branding/export/logo-lockup.png`, so the name never appears without
/// saying what Savvo does. It is the logo, so it keeps its own typeface
/// (Poppins) whatever text style the app uses.
class SavvoWordmark extends StatelessWidget {
  /// Creates the lockup with "savvo" set at [size] points.
  const SavvoWordmark({super.key, this.size = 28, this.color, this.accent});

  /// What sits beside the name, everywhere it appears.
  static const descriptor = 'UPI expense tracker';

  static const _family = 'Poppins';

  /// Font size of "savvo"; the descriptor and rule scale with it.
  final double size;

  /// Colour of "savvo". Defaults to [SavvoColors.ink].
  final Color? color;

  /// Colour of the rule and descriptor. Defaults to [SavvoColors.deepMint].
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final ink =
        color ?? CupertinoDynamicColor.resolve(SavvoColors.ink, context);
    final tint =
        accent ?? CupertinoDynamicColor.resolve(SavvoColors.deepMint, context);
    return Semantics(
      label: 'savvo, $descriptor',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'savvo',
            style: SavvoText.body
                .copyWith(
                  fontFamily: _family,
                  fontSize: size,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.005 * size,
                  height: 1,
                  color: ink,
                )
                .resolve(context),
          ),
          SizedBox(width: size * 0.3),
          Container(width: 1.5, height: size * 0.8, color: tint),
          SizedBox(width: size * 0.24),
          Text(
            // Two short lines, so the lockup stays compact.
            'UPI expense\ntracker',
            style: SavvoText.caption
                .copyWith(
                  fontFamily: _family,
                  fontSize: size * 0.36,
                  fontWeight: FontWeight.w600,
                  height: 1.12,
                  color: tint,
                )
                .resolve(context),
          ),
        ],
      ),
    );
  }
}
