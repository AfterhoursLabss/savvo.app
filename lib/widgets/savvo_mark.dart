import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../core/theme/theme.dart';

/// The Savvo logo (the rising tick) with a little life: tap it and the
/// lower half dips, then springs back up past the line, like a chart
/// recovering. It never moves on its own.
///
/// Colours follow the brand: mint over Deep Mint in light mode, dark green
/// over mint in dark mode. Set [interactive] to false for a static mark.
class SavvoLogo extends StatefulWidget {
  /// Creates the logo, [size] points wide.
  const SavvoLogo({
    super.key,
    this.size = 64,
    this.interactive = true,
    this.onMint = false,
    this.onSky = false,
  });

  /// Width (the mark is drawn in a square box).
  final double size;

  /// Whether a tap plays the dip-and-rise.
  final bool interactive;

  /// Set when the logo sits on a mint surface (badges, mint tiles): the top
  /// half turns white, otherwise it would vanish into the mint.
  final bool onMint;

  /// Set when the logo stands in Home's sky or one like it.
  final bool onSky;

  @override
  State<SavvoLogo> createState() => _SavvoLogoState();
}

class _SavvoLogoState extends State<SavvoLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: 1,
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mark = AnimatedBuilder(
      animation: _c,
      builder: (context, _) => SavvoMark(
        size: widget.size,
        drop: savvoMarkDrop(_c.value),
        onMint: widget.onMint,
        onSky: widget.onSky,
      ),
    );
    if (!widget.interactive) return ExcludeSemantics(child: mark);
    return Semantics(
      label: 'Savvo logo',
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          _c.forward(from: 0);
        },
        child: mark,
      ),
    );
  }
}

/// How far the lower half sits below its place at moment [t] (0..1) of a
/// dip-and-rise: down for the first 30%, then back up with a small
/// overshoot. 0 at both ends. Shared by [SavvoLogo] and the launch intro.
double savvoMarkDrop(double t) {
  const dip = Interval(0, 0.3, curve: Curves.easeInOut);
  const rise = Interval(0.3, 1, curve: Curves.easeOutBack);
  return 8 * dip.transform(t) * (1 - rise.transform(t));
}

/// The mark drawn at one moment: [drop] moves the lower half down (in
/// 64-unit design space; negative lifts it). Stateless, so animations can
/// drive it frame by frame.
///
/// [onMint] draws the white-topped variant used on mint backgrounds (the
/// app icon and splash); otherwise colours follow light/dark mode.
class SavvoMark extends StatelessWidget {
  /// Creates the mark, [size] points wide.
  const SavvoMark({
    super.key,
    this.size = 64,
    this.drop = 0,
    this.onMint = false,
    this.onSky = false,
  });

  /// Width of the square box (the coin spans 52/64 of it).
  final double size;

  /// Offset of the lower half, in design units (the box is 64).
  final double drop;

  /// Use the white-topped variant for mint backgrounds.
  final bool onMint;

  /// Use the variant for [SavvoColors.sky], which follows light and dark.
  final bool onSky;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: SavvoMarkPainter(
        drop: drop,
        top: onMint
            ? SavvoColors.logoTopOnMint
            : CupertinoDynamicColor.resolve(
                onSky ? SavvoColors.logoTopOnSky : SavvoColors.logoTop,
                context,
              ),
        // On mint the light-mode Deep Mint stays, even in dark mode.
        bottom: onMint
            ? SavvoColors.deepMint.color
            : CupertinoDynamicColor.resolve(SavvoColors.deepMint, context),
      ),
    );
  }
}

/// Paints the mark in a 64×64 design space scaled to the canvas. Same
/// geometry as `branding/logo/savvo-mark.svg`.
class SavvoMarkPainter extends CustomPainter {
  /// Creates the painter with colours already resolved.
  const SavvoMarkPainter({
    this.drop = 0,
    required this.top,
    required this.bottom,
  });

  /// Offset of the lower half, in design units.
  final double drop;

  /// Colour of the half above the tick line.
  final Color top;

  /// Colour of the half below it.
  final Color bottom;

  static const _center = Offset(32, 32);
  static const _radius = 26.0;

  /// The coin above the tick line.
  static final _top = Path()
    ..moveTo(6.165, 34.928)
    ..lineTo(24.598, 43.343)
    ..lineTo(53.578, 17.496)
    ..arcToPoint(
      const Offset(6.165, 34.928),
      radius: const Radius.circular(_radius),
      clockwise: false,
    )
    ..close();

  /// The coin below it: a line that dips, then climbs.
  static final _bottom = Path()
    ..moveTo(7.409, 40.443)
    ..lineTo(25.402, 48.657)
    ..lineTo(55.804, 21.542)
    ..arcToPoint(
      const Offset(7.409, 40.443),
      radius: const Radius.circular(_radius),
      largeArc: true,
    )
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 64)
      ..drawPath(_top, Paint()..color = top);
    if (drop == 0) {
      canvas.drawPath(_bottom, Paint()..color = bottom);
    } else {
      // Slides inside the coin, so it reads as the line moving.
      canvas
        ..clipPath(
          Path()..addOval(Rect.fromCircle(center: _center, radius: _radius)),
        )
        ..drawPath(_bottom.shift(Offset(0, drop)), Paint()..color = bottom);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(SavvoMarkPainter old) =>
      old.drop != drop || old.top != top || old.bottom != bottom;
}
