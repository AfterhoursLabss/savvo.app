import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import '../../../core/theme/theme.dart';
import '../nudge_picture.dart';

/// Draws a [NudgePicture] as a small street in the same city as Home's
/// skyline, to scale from its figures. [t] (0 to 1) is how far it has been
/// built. Purely decorative: the card's words carry the same numbers.
class NudgeScenePainter extends CustomPainter {
  /// Creates the painter.
  const NudgeScenePainter({
    required this.picture,
    required this.colors,
    required this.t,
    required this.label,
    required this.display,
  });

  /// What to draw.
  final NudgePicture picture;

  /// The card's palette.
  final SavvoScene colors;

  /// How far the picture has been built, 0 to 1.
  final double t;

  /// Text on the street and next to things.
  final TextStyle label;

  /// Letters on hoardings.
  final TextStyle display;

  /// Width over height of the drawing.
  static const aspectRatio = _w / _h;

  static const _w = 318.0, _h = 176.0;

  /// Where the street starts.
  static const _g = 148.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..scale(size.width / _w);
    final p = _Pen(canvas, colors);
    switch (picture) {
      case final ShopsPicture x:
        _shops(p, x);
      case final TowersPicture x:
        _towers(p, x);
      case final TankPicture x:
        _tank(p, x);
      case final LimitPicture x:
        _limit(p, x);
      case final WindowsPicture x:
        _windows(p, x);
      case final CountPicture x:
        switch (x.scene) {
          case CountScene.bricks:
            _bricks(p, x);
          case CountScene.parcels:
            _parcels(p, x);
          case CountScene.lateWindows:
            _late(p, x);
          case CountScene.notes:
            _notes(p, x);
          case CountScene.coins:
            _coins(p, x);
          case CountScene.trees:
            _trees(p, x);
        }
      case final HoardingsPicture x:
        _hoardings(p, x);
    }
    canvas.restore();
  }

  // ---- Shared ---------------------------------------------------------------

  /// Progress of part [i] of [n], each starting a little after the last.
  double _part(int i, int n) {
    final start = n <= 1 ? 0.0 : i / n * 0.55;
    return Curves.easeOutCubic.transform(
      ((t - start) / (1 - start) * 1.0).clamp(0.0, 1.0),
    );
  }

  /// How many of [n] things are there yet.
  int _shown(int n) => (Curves.easeOut.transform(t) * n).round();

  void _street(_Pen p) => p.rect(0, _g, _w, _h - _g, colors.deep);

  /// [text] on the street, centred on [x].
  void _caption(_Pen p, String text, double x, {double max = 290, Color? c}) =>
      _text(p, text, x, _g + (_h - _g) / 2, c ?? colors.light, max: max);

  void _text(
    _Pen p,
    String text,
    double x,
    double y,
    Color color, {
    double max = 290,
    double size = 12.5,
    TextStyle? style,
    double align = 0.5,
  }) {
    if (text.isEmpty) return;
    TextPainter lay(double s) => TextPainter(
      text: TextSpan(
        text: text,
        style: (style ?? label).copyWith(color: color, fontSize: s),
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
    tp
      ..paint(p.canvas, Offset(x - tp.width * align, y - tp.height / 2))
      ..dispose();
  }

  void _icon(_Pen p, IconData icon, double x, double y, double s, Color c) {
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: s,
          height: 1,
          color: c,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp
      ..paint(p.canvas, Offset(x - tp.width / 2, y - tp.height / 2))
      ..dispose();
  }

  /// Runs [draw] rising out of the street.
  void _rising(_Pen p, double height, double t, VoidCallback draw) {
    p.canvas
      ..save()
      ..clipRect(const Rect.fromLTWH(0, 0, _w, _g))
      ..translate(0, height * (1 - t));
    draw();
    p.canvas.restore();
  }

  // ---- Then and now ---------------------------------------------------------

  void _shops(_Pen p, ShopsPicture x) {
    final most = math.max(1, math.max(x.before, x.after));
    // Areas, not heights, match the amounts.
    double scale(int v) => v == 0 ? 0 : math.max(0.28, math.sqrt(v / most));
    p
      ..cloud(24, 22, 0.9, colors.far)
      ..cloud(x.after >= x.before ? 118 : 262, 8, 0.7, colors.far);
    for (final (i, v, cx) in [(0, x.before, 85.0), (1, x.after, 232.0)]) {
      final s = scale(v);
      if (s == 0) {
        _emptyPlot(p, cx);
      } else {
        _rising(p, 130 * s, _part(i, 2), () => _shop(p, cx, s, x));
      }
    }
    _street(p);
    _caption(p, x.beforeLabel, 85, max: 140);
    _caption(p, x.afterLabel, 232, max: 140, c: colors.lit);
  }

  /// A plot where nothing has opened yet: two posts and a rope.
  void _emptyPlot(_Pen p, double cx) {
    p
      ..rect(cx - 36, _g - 26, 4, 26, colors.near)
      ..rect(cx + 32, _g - 26, 4, 26, colors.near)
      ..line(
        Path()
          ..moveTo(cx - 34, _g - 22)
          ..quadraticBezierTo(cx, _g - 8, cx + 34, _g - 22),
        colors.near,
        2,
      );
  }

  void _shop(_Pen p, double cx, double s, ShopsPicture x) {
    final w = 146.0 * s, h = 130.0 * s, left = cx - w / 2, top = _g - h;
    final signH = h * 0.2, awnY = top + signH, awnH = h * 0.15;
    p
      ..rect(left, top, w, h, colors.light)
      ..rect(left, top, w, signH, colors.deep)
      ..rect(
        left + w * 0.035,
        awnY + awnH,
        w * 0.93,
        _g - awnY - awnH,
        colors.near,
      )
      // The door.
      ..rect(left + w * 0.64, awnY + awnH, w * 0.25, _g - awnY, colors.deep)
      ..rect(left + w * 0.765 - 0.8, awnY + awnH, 1.6, _g - awnY, colors.near);
    _icon(p, x.category.icon, cx, top + signH / 2, signH * 0.74, colors.lit);
    // The window, with what the shop sells.
    final winX = left + w * 0.1, winW = w * 0.46;
    final winY = awnY + awnH * 1.95, winH = h * 0.27;
    p.rect(winX, winY, winW, winH, colors.light);
    _icon(
      p,
      x.category.icon,
      winX + winW / 2,
      winY + winH / 2,
      winH * 0.72,
      colors.accent,
    );
    p.rect(
      winX - w * 0.02,
      winY + winH,
      winW + w * 0.04,
      h * 0.04,
      colors.deep,
    );
    // The awning, last: it hangs over everything.
    const n = 9;
    final aw = w + 10 * s, sw = aw / n, ax = cx - aw / 2;
    for (var i = 0; i < n; i++) {
      final c = i.isEven ? colors.accent : colors.light;
      final r = Rect.fromLTWH(ax + i * sw, awnY, sw + 0.3, awnH);
      p.canvas
        ..drawRect(r, p.fill(c))
        ..drawArc(
          Rect.fromCircle(
            center: Offset(r.left + sw / 2, awnY + awnH - 0.3),
            radius: sw / 2,
          ),
          0,
          math.pi,
          true,
          p.fill(c),
        );
    }
  }

  // ---- A row of buildings ---------------------------------------------------

  void _towers(_Pen p, TowersPicture x) {
    final n = x.values.length;
    final most = x.values.fold(1, math.max);
    final pitch = (_w - 34) / n, w = pitch * 0.86;
    p.circle(38, 34, 15, colors.lit);
    for (var i = 0; i < n; i++) {
      final left = 17 + i * pitch + (pitch - w) / 2;
      final lit = x.lit.contains(i);
      final v = x.values[i];
      if (v == 0) {
        if (lit) {
          p.tree(left + w / 2, _g, 0.62 * _part(i, n), colors);
        } else {
          p.rect(left, _g - 3, w, 3, colors.near);
        }
        continue;
      }
      final h = math.max(5.0, 122 * v / most) * _part(i, n);
      p.building(
        left,
        _g,
        w,
        h,
        lit ? colors.hot : colors.near,
        lit ? colors.lit : colors.background,
      );
    }
    _street(p);
    for (var i = 0; i < n; i++) {
      _caption(
        p,
        x.labels[i],
        17 + (i + 0.5) * pitch,
        max: pitch - 4,
        c: x.lit.contains(i) ? colors.lit : colors.light,
      );
    }
  }

  // ---- The tank -------------------------------------------------------------

  void _tank(_Pen p, TankPicture x) {
    p
      ..circle(272, 36, 15, colors.lit)
      ..building(0, _h, 58, 52, colors.far, colors.near)
      ..building(268, _h, 50, 64, colors.far, colors.near)
      ..rect(52, 152, 222, 24, colors.near)
      ..rect(46, 146, 234, 7, colors.deep);
    const left = 100.0, w = 104.0, h = 96.0, top = 146 - 25 - h;
    const base = top + h;
    // The stand.
    p
      ..line(
        Path()
          ..moveTo(left + 12, 146)
          ..lineTo(left + 12, base)
          ..lineTo(left + w - 12, 146)
          ..moveTo(left + w - 12, 146)
          ..lineTo(left + w - 12, base)
          ..lineTo(left + 12, 146),
        colors.deep,
        3.4,
      )
      ..rect(left - 5, base - 3, w + 10, 6, colors.deep);
    final shape = RRect.fromRectAndRadius(
      const Rect.fromLTWH(left, top, w, h),
      const Radius.circular(12),
    );
    final share = x.share.clamp(0.0, 1.0);
    final water = top + h * (1 - share * Curves.easeOutCubic.transform(t));
    p.canvas
      ..drawRRect(shape, p.fill(colors.light))
      ..save()
      ..clipRRect(shape);
    final wave = Path()..moveTo(left, water);
    for (var i = 0; i < 4; i++) {
      wave.relativeQuadraticBezierTo(w / 8, i.isEven ? -6 : 6, w / 4, 0);
    }
    wave
      ..lineTo(left + w, base)
      ..lineTo(left, base)
      ..close();
    p.canvas.drawPath(wave, p.fill(colors.accent));
    for (var i = 1; i < 4; i++) {
      p.rect(
        left,
        top + h * i / 4 - 1,
        w,
        2,
        colors.deep.withValues(alpha: 0.16),
      );
    }
    p.canvas.restore();
    p
      ..rrect(left + w / 2 - 20, top - 9, 40, 11, 4, colors.deep)
      // The pipe down into the building.
      ..line(
        Path()
          ..moveTo(left + w, base - 14)
          ..lineTo(left + w + 18, base - 14)
          ..lineTo(left + w + 18, 146),
        colors.deep,
        4,
      );
    final y = water.clamp(top + 14.0, base - 26);
    p.rect(left + w + 8, y - 1, 12, 2, colors.ink);
    _text(
      p,
      x.label,
      left + w + 26,
      y,
      colors.ink,
      size: 15,
      align: 0,
      max: 84,
    );
  }

  // ---- Under the line, or past it -------------------------------------------

  void _limit(_Pen p, LimitPicture x) {
    final top = math.max(x.projected ?? 0, math.max(x.value, x.limit));
    double y(num v) => _g - 118 * v / math.max(1, top);
    const left = 150.0, w = 104.0;
    p
      ..building(0, _g, 60, 44, colors.far, colors.near)
      ..building(58, _g, 50, 70, colors.far, colors.near)
      ..building(272, _g, 46, 58, colors.far, colors.near);
    final grown = x.value * Curves.easeOutCubic.transform(t);
    final h = _g - y(grown), line = y(x.limit);
    p.building(left, _g, w, h, colors.hot, colors.lit);
    if (grown < x.limit || x.projected != null) {
      // Everything under the line is ordinary; only the rest is loud.
      p.building(left, _g, w, h, colors.near, colors.light);
    } else {
      p.canvas
        ..save()
        ..clipRect(Rect.fromLTRB(left, line, left + w, _g));
      p.building(left, _g, w, h, colors.near, colors.light);
      p.canvas.restore();
    }
    final projected = x.projected;
    if (projected != null && t > 0.45) {
      // Scaffolding up to where the month is heading.
      final u = ((t - 0.45) / 0.55).clamp(0.0, 1.0);
      final roof = y(x.value), to = roof - (roof - y(projected)) * u;
      final poles = Path();
      for (var i = 0; i <= 4; i++) {
        poles
          ..moveTo(left + 2 + i * (w - 4) / 4, roof)
          ..lineTo(left + 2 + i * (w - 4) / 4, to);
      }
      for (var b = roof; b >= to; b -= 11) {
        poles
          ..moveTo(left - 3, b)
          ..lineTo(left + w + 3, b);
      }
      poles
        ..moveTo(left - 3, to)
        ..lineTo(left + w + 3, to);
      p.line(poles, colors.hot, 1.8);
    }
    for (var d = 14.0; d < _w - 14; d += 9) {
      p.rect(d, line - 1, 5, 2, colors.ink);
    }
    _text(p, x.limitLabel, 14, line - 11, colors.ink, align: 0, max: 130);
    _street(p);
    _caption(p, x.valueLabel, left + w / 2, max: 210);
  }

  // ---- Lit windows ----------------------------------------------------------

  void _windows(_Pen p, WindowsPicture x) {
    const cols = 10, rows = 5, left = 54.0, w = 210.0, h = 104.0;
    p
      ..building(0, _g, 44, 66, colors.far, colors.near)
      ..building(274, _g, 44, 82, colors.far, colors.near)
      ..rect(left, _g - h, w, h, colors.near)
      ..rect(left - 5, _g - h - 5, w + 10, 6, colors.deep);
    final category = x.category;
    if (category != null) {
      p
        ..rect(156, 30, 6, 12, colors.deep)
        ..circle(159, 19, 17, colors.deep);
      _icon(p, category.icon, 159, 19, 18, colors.lit);
    }
    final lit = _shown((x.share.clamp(0, 100) * cols * rows / 100).round());
    for (var i = 0; i < cols * rows; i++) {
      // From the ground up, so the lit floors read as an amount.
      final row = rows - 1 - i ~/ cols, col = i % cols;
      p.rect(
        left + 12 + col * 19.2,
        _g - h + 10 + row * 18.6,
        12,
        12,
        i < lit ? colors.lit : colors.far,
      );
    }
    _street(p);
    _caption(p, x.label, _w / 2, c: colors.lit);
  }

  // ---- One per payment ------------------------------------------------------

  void _bricks(_Pen p, CountPicture x) {
    final n = math.min(x.count, x.scene.most);
    var base = 1;
    while (base * (base + 1) ~/ 2 < n) {
      base++;
    }
    final sizes = <int>[];
    for (var left = n, k = base; left > 0; left -= k, k--) {
      sizes.add(math.min(left, k));
    }
    final h = math.min(15.0, 112 / sizes.length - 2);
    p
      ..building(0, _g, 48, 58, colors.far, colors.near)
      ..building(268, _g, 50, 80, colors.far, colors.near);
    final tones = [colors.accent, colors.light, colors.near, colors.deep];
    final shown = _shown(n);
    var k = 0;
    for (final (row, size) in sizes.indexed) {
      for (var i = 0; i < size; i++, k++) {
        if (k >= shown) break;
        p.rrect(
          159 - (size * 26 - 2) / 2 + i * 26,
          _g - (row + 1) * (h + 2) + 2,
          24,
          h,
          2,
          tones[(i + row * 3) % 4],
        );
      }
    }
    if (shown == n) p.chai(159, _g - sizes.length * (h + 2), colors);
    _street(p);
    _caption(p, x.label, _w / 2);
  }

  void _parcels(_Pen p, CountPicture x) {
    p
      ..circle(282, 32, 15, colors.lit)
      ..building(0, _g, 62, 104, colors.far, colors.near)
      ..building(60, _g, 62, 74, colors.near, colors.far)
      ..building(258, _g, 60, 78, colors.far, colors.near);
    final ride = Curves.easeOutCubic.transform(t);
    p.scooter(44 - 70 * (1 - ride), _g, 0.92, colors);
    final n = math.min(x.count, x.scene.most), shown = _shown(n);
    var k = 0;
    for (var row = 0; k < n; row++) {
      final size = 5 - row;
      for (var i = 0; i < size && k < n; i++, k++) {
        if (k >= shown) break;
        final left = 150 + row * 15.0 + i * 30, top = _g - (row + 1) * 23;
        p
          ..rrect(
            left,
            top,
            27,
            21,
            2.5,
            (i + row).isEven ? colors.light : colors.near,
          )
          ..rect(left + 11.5, top, 4, 9, colors.accent);
      }
      if (k >= shown) break;
    }
    _street(p);
    _caption(p, x.label, _w / 2);
  }

  void _late(_Pen p, CountPicture x) {
    p.moon(262, 34, 17, colors.lit, colors.background);
    for (final (sx, sy) in const [
      (36.0, 26.0),
      (92.0, 14.0),
      (150.0, 34.0),
      (206.0, 16.0),
    ]) {
      p.circle(sx, sy, 1.6, colors.light);
    }
    const homes = [
      (12.0, 62.0, 70.0),
      (76.0, 54.0, 100.0),
      (132.0, 66.0, 82.0),
      (200.0, 50.0, 62.0),
      (252.0, 56.0, 88.0),
    ];
    final windows = <Rect>[];
    for (final (left, w, h) in homes) {
      p.rect(left, _g - h, w, h, colors.hot);
      final cols = (w - 8) ~/ 13;
      final pad = (w - cols * 13 + 6) / 2;
      for (var y = _g - h + 10; y < _g - 14; y += 18) {
        for (var c = 0; c < cols; c++) {
          windows.add(Rect.fromLTWH(left + pad + c * 13, y, 7, 10));
        }
      }
    }
    final n = math.min(x.count, x.scene.most), shown = _shown(n);
    // Spread over the street, always the same windows. 23 has no factor in
    // common with the window count, so none repeats.
    final on = {for (var i = 0; i < shown; i++) (i * 23 + 7) % windows.length};
    for (final (i, r) in windows.indexed) {
      p.canvas.drawRect(r, p.fill(on.contains(i) ? colors.lit : colors.near));
    }
    _street(p);
    _caption(p, x.label, _w / 2, c: colors.lit);
  }

  void _notes(_Pen p, CountPicture x) {
    p
      ..cloud(26, 18, 0.9, colors.far)
      ..building(0, _g, 60, 64, colors.far, colors.near)
      ..building(262, _g, 56, 84, colors.far, colors.near)
      // The machine.
      ..rrect(80, 28, 84, 124, 6, colors.accent)
      ..rect(80, 28, 84, 20, colors.deep)
      ..rrect(92, 56, 60, 32, 3, colors.light)
      ..rect(98, 64, 30, 4, colors.near)
      ..rect(98, 73, 42, 4, colors.near)
      ..rrect(92, 98, 60, 9, 2, colors.deep);
    for (var i = 0; i < 6; i++) {
      p.rrect(98 + (i % 3) * 17, 114 + (i ~/ 3) * 11, 13, 7, 1.5, colors.light);
    }
    final n = math.min(x.count, x.scene.most), shown = _shown(n);
    for (var i = 0; i < shown; i++) {
      final top = _g - 15 - i * 15.5;
      final left = 184.0 + (i.isEven ? 0 : 5);
      p
        ..rrect(left, top, 62, 14, 2, i.isEven ? colors.light : colors.near)
        ..circle(
          left + 31,
          top + 7,
          4.2,
          i.isEven ? colors.near : colors.light,
        );
    }
    _street(p);
    _caption(p, x.label, _w / 2);
  }

  void _coins(_Pen p, CountPicture x) {
    p
      ..building(0, _g, 50, 72, colors.far, colors.near)
      ..building(272, _g, 46, 90, colors.far, colors.near);
    const left = 66.0, w = 128.0;
    p.canvas.drawPath(
      Path()
        ..moveTo(left - 8, 58)
        ..lineTo(left + w / 2, 20)
        ..lineTo(left + w + 8, 58)
        ..close(),
      p.fill(colors.deep),
    );
    p
      ..circle(left + w / 2, 45, 6, colors.lit)
      ..rect(left, 58, w, 9, colors.accent)
      ..rect(left + 6, 67, w - 12, 66, colors.near);
    for (var i = 0; i < 5; i++) {
      p.rect(left + 6 + i * 25.5, 67, 14, 66, colors.light);
    }
    p
      ..rect(left - 4, 133, w + 8, 8, colors.accent)
      ..rect(left - 12, 140, w + 24, 8, colors.deep);
    final n = math.min(x.count, x.scene.most), shown = _shown(n);
    for (var i = 0; i < shown; i++) {
      final cx = 218.0 + (i ~/ 6) * 30;
      final cy = _g - 6 - (i % 6) * 9.0;
      p
        ..rrect(cx - 12, cy - 3, 25, 8, 3, colors.deep)
        ..rrect(cx - 12, cy - 4, 25, 7, 3, colors.lit);
    }
    _street(p);
    _caption(p, x.label, _w / 2);
  }

  void _trees(_Pen p, CountPicture x) {
    p
      ..circle(272, 34, 15, colors.lit)
      ..building(0, _g, 54, 62, colors.far, colors.near)
      ..building(50, _g, 60, 40, colors.far, colors.near)
      ..building(196, _g, 58, 50, colors.far, colors.near)
      ..building(252, _g, 66, 74, colors.far, colors.near);
    final n = math.min(x.count, x.scene.most);
    final pitch = math.min(82.0, 270 / n);
    final scale = math.min(1.25, pitch / 56);
    for (var i = 0; i < n; i++) {
      p.tree(
        _w / 2 + (i - (n - 1) / 2) * pitch,
        _g,
        scale * _part(i, n),
        colors,
      );
    }
    _street(p);
    _caption(p, x.label, _w / 2);
  }

  // ---- Repeat payments ------------------------------------------------------

  void _hoardings(_Pen p, HoardingsPicture x) {
    p
      ..building(0, _h, 46, 74, colors.far, colors.near)
      ..building(276, _h, 42, 92, colors.far, colors.near)
      ..building(30, _h, 258, 48, colors.near, colors.background)
      ..rect(24, _h - 52, 270, 6, colors.deep);
    final more = x.names.length > 4;
    final boards = [
      for (final n in x.names.take(more ? 3 : 4)) _initial(n),
      if (more) '+${x.names.length - 3}',
    ];
    const roof = _h - 52, w = 56.0, h = 54.0;
    final pitch = math.min(76.0, 250 / boards.length);
    for (final (i, text) in boards.indexed) {
      final u = _part(i, boards.length);
      final cx = _w / 2 + (i - (boards.length - 1) / 2) * pitch;
      final top = roof - 22 - h * u;
      p
        ..rect(cx - 17, top + h * u, 4, 22, colors.deep)
        ..rect(cx + 13, top + h * u, 4, 22, colors.deep)
        ..rect(cx - w / 2, top, w, h * u, colors.deep)
        ..rect(
          cx - w / 2 + 3,
          top + 3,
          w - 6,
          math.max(0, h * u - 6),
          i.isEven ? colors.accent : colors.light,
        );
      if (u > 0.75) {
        _text(
          p,
          text,
          cx,
          top + h * u / 2,
          i.isEven ? colors.background : colors.deep,
          style: display,
          size: 30,
          max: w - 12,
        );
      }
    }
  }

  static String _initial(String name) {
    final m = RegExp(r'[\p{L}\p{N}]', unicode: true).firstMatch(name);
    return (m?.group(0) ?? '•').toUpperCase();
  }

  @override
  bool shouldRepaint(NudgeScenePainter old) =>
      old.t != t ||
      old.colors != colors ||
      old.label != label ||
      !identical(old.picture, picture);
}

/// Flat shapes the scenes are built from.
class _Pen {
  _Pen(this.canvas, this.colors);

  final Canvas canvas;
  final SavvoScene colors;

  Paint fill(Color c) => Paint()..color = c;

  void rect(double x, double y, double w, double h, Color c) =>
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), fill(c));

  void rrect(double x, double y, double w, double h, double r, Color c) =>
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
        fill(c),
      );

  void circle(double x, double y, double r, Color c) =>
      canvas.drawCircle(Offset(x, y), r, fill(c));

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

  void cloud(double x, double y, double s, Color c) {
    circle(x + 10 * s, y + 10 * s, 10 * s, c);
    circle(x + 24 * s, y + 6 * s, 14 * s, c);
    circle(x + 40 * s, y + 11 * s, 9 * s, c);
    rect(x + 10 * s, y + 10 * s, 30 * s, 10 * s, c);
  }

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
}
