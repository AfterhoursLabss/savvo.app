import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import '../core/theme/theme.dart';

/// One burst of confetti falling from the top; [t] runs 0 → 1 once. Used by
/// the tour's finish and feature unlocks.
class ConfettiPainter extends CustomPainter {
  /// Creates the painter at moment [t].
  ConfettiPainter(this.t);

  /// How far through the burst (0 → 1).
  final double t;

  static const _colors = [
    SavvoColors.mint,
    SavvoColors.peach,
    SavvoColors.lavender,
    SavvoColors.butter,
    SavvoColors.skyTile,
    SavvoColors.rose,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (t == 0 || t == 1) return;
    final rnd = math.Random(7);
    final paint = Paint();
    for (var i = 0; i < 60; i++) {
      final x0 = rnd.nextDouble() * size.width;
      final drift = (rnd.nextDouble() - 0.5) * 120;
      final speed = 0.6 + rnd.nextDouble() * 0.6;
      final y = -20 + t * speed * (size.height + 40);
      final x = x0 + drift * t;
      final spin = t * 10 * (rnd.nextBool() ? 1 : -1);
      paint.color = _colors[i % _colors.length].withValues(
        alpha: (1 - t).clamp(0, 1),
      );
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(spin)
        ..drawRect(const Rect.fromLTWH(-4, -2, 8, 4), paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(ConfettiPainter old) => old.t != t;
}
