import 'package:flutter/cupertino.dart';

import '../../../core/theme/theme.dart';

/// Soft colour behind the top of Home: a mint wash and three blurred
/// gradient blobs (mint, lavender, peach). It fades and drifts in once,
/// then moves at half speed as the page scrolls (parallax) and fades away.
/// Purely decorative; no patterns or line art.
class HomeBackdrop extends StatelessWidget {
  /// Creates the backdrop following [scroll].
  const HomeBackdrop({super.key, required this.scroll});

  /// The Home scroll view's controller.
  final ScrollController scroll;

  /// Height of the illustrated area.
  static const height = 460.0;

  @override
  Widget build(BuildContext context) {
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 1100),
          curve: Curves.easeOutCubic,
          builder: (context, enter, _) => AnimatedBuilder(
            animation: scroll,
            builder: (context, _) {
              final offset = scroll.hasClients ? scroll.offset : 0.0;
              final fade = (1 - offset / 360).clamp(0.0, 1.0);
              return Transform.translate(
                offset: Offset(0, -offset * 0.45 + (1 - enter) * 16),
                child: Opacity(
                  opacity: enter * fade,
                  child: SizedBox(
                    height: height,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _BackdropPainter(dark: dark, grow: enter),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter({required this.dark, required this.grow});

  final bool dark;
  final double grow;

  void _blob(Canvas canvas, Offset c, double r, Color color, double alpha) {
    final rect = Rect.fromCircle(center: c, radius: r * (0.85 + 0.15 * grow));
    canvas.drawCircle(
      c,
      rect.width / 2,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: 0),
          ],
        ).createShader(rect),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final a = dark ? 0.32 : 0.8;
    // A soft wash from the top so the header reads as one illustrated area.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            SavvoIllustration.blobMint.withValues(alpha: dark ? 0.10 : 0.28),
            SavvoIllustration.blobMint.withValues(alpha: 0),
          ],
        ).createShader(Offset.zero & size),
    );
    _blob(canvas, Offset(w * 0.05, 40), 230, SavvoIllustration.blobMint, a);
    _blob(
      canvas,
      Offset(w * 0.95, 70),
      200,
      SavvoIllustration.blobLavender,
      a * 0.8,
    );
    _blob(
      canvas,
      Offset(w * 0.85, 330),
      170,
      SavvoIllustration.blobPeach,
      a * 0.6,
    );
  }

  @override
  bool shouldRepaint(_BackdropPainter old) =>
      old.dark != dark || old.grow != grow;
}
