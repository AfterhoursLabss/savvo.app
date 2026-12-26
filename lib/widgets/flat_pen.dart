import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import '../core/theme/theme.dart';

/// Draws the app's flat pictures: plain shapes, a few city props and text.
/// Coordinates are the picture's own; scale the canvas first.
class FlatPen {
  /// Creates a pen drawing on [canvas].
  const FlatPen(this.canvas);

  /// Where it draws.
  final Canvas canvas;

  /// A flat fill of [c].
  Paint fill(Color c) => Paint()..color = c;

  /// A rectangle.
  void rect(double x, double y, double w, double h, Color c) =>
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), fill(c));

  /// A rectangle with corners of radius [r].
  void rrect(double x, double y, double w, double h, double r, Color c) =>
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
        fill(c),
      );

  /// A disc.
  void circle(double x, double y, double r, Color c) =>
      canvas.drawCircle(Offset(x, y), r, fill(c));

  /// The outline of [path], [w] wide.
  void line(Path path, Color c, double w) => canvas.drawPath(
    path,
    Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round,
  );

  /// A flat-roofed building standing on [ground], windows from the top.
  void building(
    double x,
    double ground,
    double w,
    double h,
    Color wall,
    Color window,
  ) {
    rect(x, ground - h, w, h, wall);
    const ww = 5.5, wh = 8.0, gx = 6.0, gy = 9.0;
    final cols = math.max(1, (w - gx) ~/ (ww + gx));
    final pad = (w - cols * ww - (cols - 1) * gx) / 2;
    for (var y = 10.0; y + wh + 5 <= h; y += wh + gy) {
      for (var c = 0; c < cols; c++) {
        rect(x + pad + c * (ww + gx), ground - h + y, ww, wh, window);
      }
    }
  }

  /// A small cloud.
  void cloud(double x, double y, double s, Color c) {
    circle(x + 10 * s, y + 10 * s, 10 * s, c);
    circle(x + 24 * s, y + 6 * s, 14 * s, c);
    circle(x + 40 * s, y + 11 * s, 9 * s, c);
    rect(x + 10 * s, y + 10 * s, 30 * s, 10 * s, c);
  }

  /// A crescent moon against [sky].
  void moon(double x, double y, double r, Color c, Color sky) =>
      canvas.drawPath(
        Path.combine(
          PathOperation.difference,
          Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r)),
          Path()..addOval(
            Rect.fromCircle(
              center: Offset(x + r * 0.45, y - r * 0.22),
              radius: r * 0.86,
            ),
          ),
        ),
        fill(c),
      );

  /// A round tree standing on [ground].
  void tree(double x, double ground, double s, SavvoScene c) {
    if (s <= 0) return;
    rect(x - 2.5 * s, ground - 34 * s, 5 * s, 34 * s, c.deep);
    circle(x - 13 * s, ground - 42 * s, 15 * s, c.accent);
    circle(x + 13 * s, ground - 44 * s, 15 * s, c.accent);
    circle(x, ground - 58 * s, 19 * s, c.accent);
    circle(x + 6 * s, ground - 62 * s, 6 * s, c.near);
  }

  /// A glass of cutting chai with steam, standing on [y].
  void chai(double x, double y, SavvoScene c) {
    canvas.drawPath(
      Path()
        ..moveTo(x - 9, y - 15)
        ..lineTo(x + 9, y - 15)
        ..lineTo(x + 6.5, y)
        ..lineTo(x - 6.5, y)
        ..close(),
      fill(c.deep),
    );
    line(
      Path()
        ..moveTo(x - 4, y - 19)
        ..quadraticBezierTo(x - 7, y - 23, x - 4, y - 27)
        ..moveTo(x + 4, y - 19)
        ..quadraticBezierTo(x + 1, y - 23, x + 4, y - 27),
      c.near,
      2,
    );
  }

  /// A delivery scooter with a box, back wheel near [x].
  void scooter(double x, double ground, double s, SavvoScene c) {
    canvas
      ..save()
      ..translate(x, ground)
      ..scale(s);
    line(
      Path()
        ..moveTo(74, -14)
        ..lineTo(62, -66)
        ..moveTo(54, -68)
        ..lineTo(66, -65),
      c.deep,
      5,
    );
    canvas
      ..drawPath(
        Path()
          ..moveTo(-2, -20)
          ..cubicTo(-2, -44, 14, -46, 34, -44)
          ..lineTo(38, -24)
          ..lineTo(50, -24)
          ..lineTo(59, -54)
          ..lineTo(67, -52)
          ..lineTo(62, -14)
          ..lineTo(24, -14)
          ..cubicTo(20, -26, 4, -26, -2, -20)
          ..close(),
        fill(c.accent),
      )
      ..drawPath(
        Path()
          ..moveTo(60, -24)
          ..cubicTo(68, -34, 86, -32, 90, -18)
          ..lineTo(82, -20)
          ..cubicTo(78, -26, 70, -26, 62, -18)
          ..close(),
        fill(c.accent),
      );
    rrect(8, -51, 32, 7, 3.5, c.deep);
    for (final wheel in const [10.0, 76.0]) {
      circle(wheel, -14, 14, c.deep);
      circle(wheel, -14, 6, c.light);
    }
    circle(66, -57, 4.5, c.lit);
    rrect(-14, -86, 38, 35, 4, c.light);
    rrect(-14, -86, 38, 9, 3, c.deep);
    rrect(-1, -70, 12, 8, 2, c.accent);
    canvas.restore();
  }

  /// One line of [text] with its baseline at [y]. [align] is where [x] falls
  /// on it: 0 left, 0.5 middle, 1 right. Shrinks to fit [max]. Returns how
  /// wide it came out.
  ///
  /// [display] sets it in the headings' font; ₹ comes from the text font.
  double text(
    String text,
    double x,
    double y,
    double size,
    Color color, {
    double align = 0,
    bool display = false,
    FontWeight weight = FontWeight.w500,
    double spacing = 0,
    double max = double.infinity,
  }) {
    if (text.isEmpty) return 0;
    TextPainter lay(double s) => TextPainter(
      text: TextSpan(
        text: text,
        style: _style(s, color, display: display, weight: weight).copyWith(
          letterSpacing: spacing * s / size,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    var tp = lay(size);
    if (tp.width > max) {
      final s = size * max / tp.width;
      tp.dispose();
      tp = lay(s);
    }
    final width = tp.width;
    final base = tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    tp
      ..paint(canvas, Offset(x - width * align, y - base))
      ..dispose();
    return width;
  }

  /// [text] over as many lines as it needs within [width], at most [lines],
  /// starting with its top at [y]. Set smaller until it fits. Returns the
  /// bottom.
  double paragraph(
    String text,
    double x,
    double y,
    double width,
    double size,
    Color color, {
    bool display = false,
    FontWeight weight = FontWeight.w500,
    double leading = 1.3,
    int lines = 3,
    TextAlign align = TextAlign.left,
  }) {
    for (var s = size; ; s *= 0.94) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: _style(
            s,
            color,
            display: display,
            weight: weight,
          ).copyWith(height: leading),
        ),
        textDirection: TextDirection.ltr,
        textAlign: align,
        maxLines: lines,
        ellipsis: '…',
      )..layout(minWidth: width, maxWidth: width);
      if (tp.didExceedMaxLines && s > size * 0.55) {
        tp.dispose();
        continue;
      }
      final height = tp.height;
      tp
        ..paint(canvas, Offset(x, y))
        ..dispose();
      return y + height;
    }
  }

  /// [icon] centred on ([x], [y]).
  void icon(IconData icon, double x, double y, double size, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: size,
          height: 1,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp
      ..paint(canvas, Offset(x - tp.width / 2, y - tp.height / 2))
      ..dispose();
  }

  /// A dashed horizontal line.
  void dashes(double x0, double x1, double y, Color c, {double w = 1}) {
    for (var x = x0; x < x1; x += 7) {
      rect(x, y - w / 2, math.min(3.2, x1 - x), w, c);
    }
  }

  static TextStyle _style(
    double size,
    Color color, {
    required bool display,
    required FontWeight weight,
  }) => display
      ? TextStyle(
          fontFamily: savvoDisplayFamily,
          fontFamilyFallback: const [savvoFontFamily],
          fontSize: size,
          letterSpacing: -0.012 * size,
          color: color,
        )
      : TextStyle(
          fontFamily: savvoFontFamily,
          fontSize: size,
          fontWeight: weight,
          color: color,
        );
}
