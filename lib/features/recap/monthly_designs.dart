import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import '../../data/month_cycle.dart';
import '../../widgets/flat_pen.dart';
import 'card_palette.dart';
import 'card_words.dart';
import 'recap.dart';

/// Twelve postcards, one for each month of the year: the user's own days as
/// a city, in that month's season.
abstract final class MonthlyDesigns {
  static const _bold = FontWeight.w600;
  static const _paper = Color(0xFFFFFDF7);
  static const _print = Color(0xFF33241B);
  static const _faded = Color(0xFF7D6E62);
  static const _white = Color(0xFFFFFFFF);
  static const _gold = Color(0xFFFFE796);
  static const _marigold = Color(0xFFF6A821);
  static const _leaf = Color(0xFF4C8F4A);
  static const _orange = CardPalette.orange;

  /// The picture on the card, and the ground its buildings stand on.
  static const _window = Rect.fromLTRB(42, 52, 318, 314);
  static const _ground = 298.0;

  /// The words over the month's name change every year.
  static const _greetings = [
    'Greetings from', 'With love from', 'A postcard from', //
    'All well here in', 'Notes from',
  ];

  /// Draws the postcard of [r]'s month.
  static void paint(FlatPen p, Recap r, CardPalette c, bool amounts) {
    final scene = _scenes[r.month - 1];
    p.rect(0, 0, 360, 640, c.background);
    p.canvas
      ..save()
      ..translate(180, 280)
      ..rotate(1.4 * math.pi / 180)
      ..translate(-180, -280);
    p.rrect(30, 40, 300, 478, 3, _paper);

    p.canvas
      ..save()
      ..clipRect(_window)
      ..drawRect(_window, p.fill(scene.sky));
    scene.behind(p);
    _city(p, r, scene);
    p.rect(42, _ground - 2, 276, 18, scene.street);
    scene.front(p);
    p
      ..text(
        _greetings[r.monthYear % _greetings.length],
        58,
        84,
        13,
        scene.ink,
        weight: _bold,
      )
      ..text(
        _months[r.month - 1],
        56,
        122,
        40,
        scene.ink,
        display: true,
        max: 170,
      );
    p.canvas.restore();

    _letter(p, r, amounts);
    _postage(p, r, scene);
    p.canvas.restore();
  }

  /// A building per day; weekends stand out, and a day without spending is
  /// a gap between them.
  static void _city(FlatPen p, Recap r, _Scene s) {
    final slot = 270 / r.days.length;
    final most = math.max(1, r.biggestDay.paise);
    for (final (i, d) in r.days.indexed) {
      if (d.payments == 0) continue;
      final h = 16 + 126 * math.pow(d.paise / most, 0.7).toDouble();
      final x = 45 + i * slot;
      final w = slot - 1.1;
      p.rect(
        x,
        _ground - h,
        w,
        h,
        d.day.weekday >= DateTime.saturday ? s.weekend : s.building,
      );
      for (var y = 6.0, n = 0; y < h - 6 && n < d.payments; y += 9, n++) {
        p.rect(x + w / 2 - 1.3, _ground - h + y, 2.6, 4, s.window);
      }
    }
  }

  static void _letter(FlatPen p, Recap r, bool amounts) {
    final change = comparison(r);
    final before = _months[(r.month + 10) % 12];
    final next = _months[r.month % 12];
    final big = r.biggestDay.day;
    final lines = [
      if (amounts) '${wholeRupees(r.paise)} in all.',
      '${count(r.payments, 'payment')}, ${leading(r)} '
          '(${shareLabel(r.top.share)}).',
      if (r.quietDays > 0)
        '${count(r.quietDays, 'day')} without spending a rupee.',
      if (change != null && change != 'About the same')
        change.endsWith('times')
            ? '$change what $before came to.'
            : '$change than $before.',
      'The ${ordinal(big.day)} was the big one.',
      'Be kind to $next.',
    ];
    p.text('Dear $next,', 52, 350, 20, _print, display: true, max: 180);
    for (final (i, line) in lines.take(4).indexed) {
      final y = 376 + i * 21.0;
      p
        ..text(line, 52, y, 12.5, _print, max: 176)
        ..rect(52, y + 6, 176, 0.9, const Color(0xFFE9DCCF));
    }
    p
      ..text('Me', 52, 476, 20, _orange, display: true)
      ..text(r.dates, 52, 499, 9.5, _faded, max: 176)
      ..rect(240, 336, 1, 164, const Color(0xFFE9DCCF));
  }

  static void _postage(FlatPen p, Recap r, _Scene s) {
    // The stamp, with its perforated edge.
    p.rect(254, 338, 56, 68, s.stamp);
    p
      ..circle(282, 364, 13, _gold)
      ..text('${r.month}', 282, 397, 17, _white, align: 0.5, display: true);
    for (var a = 0; a < 8; a++) {
      p
        ..circle(254 + a * 8, 338, 2.6, _paper)
        ..circle(254 + a * 8, 406, 2.6, _paper);
    }
    for (var a = 0; a < 9; a++) {
      p
        ..circle(254, 338 + a * 8.5, 2.6, _paper)
        ..circle(310, 338 + a * 8.5, 2.6, _paper);
    }
    // The postmark.
    final mark = _print.withValues(alpha: 0.62);
    p.canvas
      ..save()
      ..translate(264, 426)
      ..rotate(-14 * math.pi / 180);
    p
      ..line(
        Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 22)),
        mark,
        1.3,
      )
      ..text(
        _months[r.month - 1].substring(0, 3).toUpperCase(),
        0,
        -1,
        10,
        mark,
        align: 0.5,
        weight: FontWeight.w700,
      )
      ..text('${r.monthYear}', 0, 10, 9, mark, align: 0.5, weight: _bold);
    for (final y in const [-8.0, 0.0, 8.0]) {
      p.rect(24, y, 30, 1.2, mark);
    }
    p.canvas.restore();
    p.text(_months[r.month % 12], 252, 468, 12, _print, max: 62);
    for (var k = 0; k < 3; k++) {
      p.rect(252, 473 + k * 12, 62, 1, const Color(0xFFD9C8B8));
    }
  }

  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June', //
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  static const _scenes = [
    _Scene(
      sky: Color(0xFFBFE1F5),
      building: Color(0xFF6DA8CC),
      weekend: Color(0xFF1F6C99),
      window: Color(0xFFE4F3FC),
      street: Color(0xFF0E2E42),
      ink: Color(0xFF0E2E42),
      stamp: Color(0xFF1F6C99),
      behind: _kites,
    ),
    _Scene(
      sky: Color(0xFFF9CFD8),
      building: Color(0xFFDD93A6),
      weekend: Color(0xFFAE4A68),
      window: Color(0xFFFFEEF1),
      street: Color(0xFF5A1F33),
      ink: Color(0xFF5A1F33),
      stamp: Color(0xFFAE4A68),
      front: _blossom,
    ),
    _Scene(
      sky: Color(0xFFFFF1DC),
      building: Color(0xFFE6CFAD),
      weekend: Color(0xFFC9A878),
      window: Color(0xFFFFFBF2),
      street: Color(0xFF3B2A1F),
      ink: Color(0xFF3B2A1F),
      stamp: Color(0xFFD6447C),
      behind: _powder,
      front: _splashes,
    ),
    _Scene(
      sky: Color(0xFFFFEDA9),
      building: Color(0xFFE2BE55),
      weekend: Color(0xFF9A6A08),
      window: Color(0xFFFFFBEA),
      street: Color(0xFF3F300B),
      ink: Color(0xFF3F300B),
      stamp: Color(0xFF4C8F4A),
      front: _mangoes,
    ),
    _Scene(
      sky: Color(0xFFFFCBA1),
      building: Color(0xFFB9582E),
      weekend: Color(0xFF7A3015),
      window: Color(0xFFFFD9A8),
      street: Color(0xFF4A2010),
      ink: Color(0xFF4A2010),
      stamp: Color(0xFFDB6027),
      behind: _bigSun,
    ),
    _Scene(
      sky: Color(0xFFB4CBD5),
      building: Color(0xFF6C8B9A),
      weekend: Color(0xFF34525F),
      window: Color(0xFFFFE796),
      street: Color(0xFF1A2F38),
      ink: Color(0xFF14262F),
      stamp: Color(0xFF34525F),
      behind: _stormClouds,
      front: _rain,
    ),
    _Scene(
      sky: Color(0xFFBFE6D6),
      building: Color(0xFF84BFA7),
      weekend: Color(0xFF3B8769),
      window: Color(0xFFF0FBF6),
      street: Color(0xFF0B3226),
      ink: Color(0xFF0B3226),
      stamp: Color(0xFF17785A),
      front: _umbrellas,
    ),
    _Scene(
      sky: Color(0xFFD5ECF8),
      building: Color(0xFF7FACC7),
      weekend: Color(0xFF2F6C92),
      window: Color(0xFFF1F9FE),
      street: Color(0xFF17405A),
      ink: Color(0xFF123349),
      stamp: Color(0xFF6B46B8),
      behind: _rainbow,
    ),
    _Scene(
      sky: Color(0xFFFFE3C2),
      building: Color(0xFFE09B58),
      weekend: Color(0xFFA85A1E),
      window: Color(0xFFFFF4E4),
      street: Color(0xFF4A2410),
      ink: Color(0xFF4A2410),
      stamp: Color(0xFFDB6027),
      front: _garlands,
    ),
    _Scene(
      sky: Color(0xFF2A1848),
      building: Color(0xFF4F387F),
      weekend: Color(0xFF8D67CE),
      window: Color(0xFFFFE796),
      street: Color(0xFF150B28),
      ink: Color(0xFFFFFFFF),
      stamp: Color(0xFF6B46B8),
      behind: _nightStars,
      front: _diyas,
    ),
    _Scene(
      sky: Color(0xFF40152F),
      building: Color(0xFF74305A),
      weekend: Color(0xFFC4588E),
      window: Color(0xFFFFE796),
      street: Color(0xFF210A18),
      ink: Color(0xFFFFFFFF),
      stamp: Color(0xFFAE4A68),
      behind: _fireworks,
      front: _lanterns,
    ),
    _Scene(
      sky: Color(0xFF17283F),
      building: Color(0xFF35506F),
      weekend: Color(0xFF7FA6CE),
      window: Color(0xFFFFE796),
      street: Color(0xFF0A1422),
      ink: Color(0xFFFFFFFF),
      stamp: Color(0xFFDB6027),
      behind: _moonlight,
      front: _stringLights,
    ),
  ];

  // ---- January: kites.
  static void _kites(FlatPen p) {
    void kite(double x, double y, double s, double turn, Color a, Color b) {
      p.canvas
        ..save()
        ..translate(x, y);
      p.line(
        Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(-10, 60, -46, 150),
        const Color(0xFFFFFFFF),
        0.9,
      );
      p.canvas
        ..rotate(turn)
        ..scale(s)
        ..drawPath(
          Path()..addPolygon(const [
            Offset(0, -20), Offset(15, 0), Offset(0, 22), Offset(-15, 0), //
          ], true),
          p.fill(a),
        )
        ..drawPath(
          Path()..addPolygon(const [
            Offset(0, -20),
            Offset(15, 0),
            Offset(-15, 0),
          ], true),
          p.fill(b),
        )
        ..drawPath(
          Path()..addPolygon(const [
            Offset(0, 21),
            Offset(5, 30),
            Offset(-5, 30),
          ], true),
          p.fill(b),
        )
        ..restore();
    }

    kite(272, 92, 1.15, 0.35, _orange, _marigold);
    kite(222, 138, 0.8, -0.3, const Color(0xFF6B46B8), const Color(0xFFDCC9F8));
    kite(300, 160, 0.72, 0.2, const Color(0xFF17785A), const Color(0xFFA8E6CF));
    kite(168, 158, 0.55, 0.45, const Color(0xFFD6447C), _gold);
  }

  // ---- February: a tree in blossom.
  static void _blossom(FlatPen p) {
    const wood = Color(0xFF6B3A3A);
    p
      ..line(
        Path()
          ..moveTo(330, 100)
          ..quadraticBezierTo(296, 88, 262, 106)
          ..moveTo(292, 93)
          ..quadraticBezierTo(276, 118, 262, 140)
          ..moveTo(312, 95)
          ..quadraticBezierTo(306, 132, 296, 156),
        wood,
        4,
      )
      ..line(
        Path()
          ..moveTo(262, 106)
          ..lineTo(250, 116)
          ..moveTo(262, 140)
          ..lineTo(244, 148),
        wood,
        2.4,
      );
    void flower(double x, double y, double s, Color c) {
      for (var i = 0; i < 5; i++) {
        final a = -math.pi / 2 + i * 2 * math.pi / 5;
        p.circle(x + 5 * s * math.cos(a), y + 5 * s * math.sin(a), 4 * s, c);
      }
      p.circle(x, y, 2.4 * s, _marigold);
    }

    const pale = Color(0xFFFFF5F7), rose = Color(0xFFE77A98);
    for (final (x, y, s, c) in const [
      (308.0, 74.0, 1.25, pale), (284.0, 98.0, 1.35, rose), //
      (262.0, 104.0, 1.0, pale), (248.0, 118.0, 0.95, rose),
      (298.0, 126.0, 1.2, pale), (270.0, 128.0, 1.0, rose),
      (244.0, 150.0, 1.05, pale), (296.0, 158.0, 1.15, rose),
      (314.0, 146.0, 0.9, pale),
    ]) {
      flower(x, y, s, c);
    }
    for (final (x, y) in const [
      (76.0, 170.0), (112.0, 206.0), (150.0, 150.0), (188.0, 190.0), //
      (214.0, 226.0), (98.0, 246.0), (262.0, 210.0), (60.0, 222.0),
      (170.0, 246.0), (300.0, 236.0),
    ]) {
      p.canvas
        ..save()
        ..translate(x, y)
        ..rotate(x)
        ..drawOval(const Rect.fromLTRB(-4, -2.2, 4, 2.2), p.fill(pale))
        ..restore();
    }
  }

  // ---- March: colours in the air, and on the walls.
  static const _colours = [
    Color(0xFFD6447C), Color(0xFFF6B73C), Color(0xFF3D8FC9), //
    Color(0xFF5FAE5A), Color(0xFF7F57C5),
  ];

  static void _powder(FlatPen p) {
    void puff(double x, double y, double s, Color c) {
      for (final (dx, dy, r) in const [
        (0.0, 0.0, 22.0), (-24.0, 6.0, 15.0), (22.0, 8.0, 17.0), //
        (-8.0, -17.0, 15.0), (14.0, -14.0, 13.0), (-40.0, 14.0, 7.0),
        (40.0, -4.0, 8.0),
      ]) {
        p.circle(x + dx * s, y + dy * s, r * s, c);
      }
    }

    puff(284, 92, 1.0, _colours[0]);
    puff(222, 128, 0.72, _colours[1]);
    puff(292, 156, 0.8, _colours[2]);
    puff(92, 166, 0.78, _colours[3]);
    puff(166, 168, 0.66, _colours[4]);
  }

  static void _splashes(FlatPen p) {
    for (final (i, (x, y, r)) in const [
      (58.0, 282.0, 7.0), (71.0, 276.0, 3.0), (104.0, 262.0, 6.0), //
      (116.0, 272.0, 3.4), (142.0, 284.0, 8.0), (156.0, 268.0, 3.0),
      (188.0, 270.0, 7.0), (200.0, 282.0, 3.6), (232.0, 276.0, 8.5),
      (247.0, 264.0, 3.2), (276.0, 284.0, 7.0), (291.0, 268.0, 5.0),
      (306.0, 280.0, 3.2), (126.0, 242.0, 2.6), (214.0, 246.0, 2.8),
    ].indexed) {
      p.circle(x, y, r, _colours[(i * 3) % 5]);
    }
  }

  // ---- April: mangoes.
  static void _mangoes(FlatPen p) {
    const dark = Color(0xFF356E37);
    p.line(
      Path()
        ..moveTo(330, 66)
        ..quadraticBezierTo(270, 54, 214, 74),
      const Color(0xFF6B4A1E),
      5,
    );
    void leaf(double x, double y, double turn, double s, Color c) {
      p.canvas
        ..save()
        ..translate(x, y)
        ..rotate(turn)
        ..scale(s)
        ..drawPath(
          Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(16, -9, 40, 0)
            ..quadraticBezierTo(16, 9, 0, 0),
          p.fill(c),
        )
        ..restore();
    }

    void mango(double x, double y, double s) {
      p.rect(x - 0.8, y - 30 * s, 1.6, 22 * s, const Color(0xFF6B4A1E));
      p.canvas
        ..save()
        ..translate(x, y)
        ..rotate(0.25)
        ..scale(s)
        ..drawPath(
          Path()
            ..moveTo(-3, -16)
            ..cubicTo(15, -20, 21, 6, 8, 17)
            ..cubicTo(-3, 25, -19, 14, -15, -3)
            ..cubicTo(-14, -11, -10, -15, -3, -16)
            ..close(),
          p.fill(const Color(0xFFF08A24)),
        )
        ..restore();
      p.circle(x - 5 * s, y - 2 * s, 4.4 * s, _marigold);
    }

    mango(298, 116, 1.15);
    mango(264, 104, 0.9);
    mango(238, 128, 1.0);
    p.rect(237.4, 70, 1.4, 36, const Color(0xFF6B4A1E));
    for (final (x, y, a, s, c) in const [
      (306.0, 62.0, 2.2, 1.2, dark), (292.0, 58.0, 0.9, 1.1, _leaf), //
      (270.0, 60.0, 2.5, 1.2, _leaf), (252.0, 62.0, 0.8, 0.9, dark),
      (236.0, 68.0, 2.7, 1.15, dark), (222.0, 72.0, 1.4, 0.9, _leaf),
      (318.0, 66.0, 1.5, 1.2, _leaf),
    ]) {
      leaf(x, y, a, s, c);
    }
  }

  // ---- May: the sun, as large as it feels.
  static void _bigSun(FlatPen p) {
    p
      ..circle(222, 200, 92, const Color(0xFFFFB37A))
      ..circle(222, 200, 70, const Color(0xFFF47B34));
    for (final (x, y, s) in const [
      (272.0, 82.0, 1.0), (296.0, 94.0, 0.8), (250.0, 98.0, 0.7), //
    ]) {
      p.line(
        Path()
          ..moveTo(x - 8 * s, y - 4 * s)
          ..quadraticBezierTo(x - 3 * s, y - 6 * s, x, y)
          ..quadraticBezierTo(x + 3 * s, y - 6 * s, x + 8 * s, y - 4 * s),
        const Color(0xFF4A2010),
        1.8,
      );
    }
  }

  // ---- June: the first rain.
  static void _stormClouds(FlatPen p) => p
    ..cloud(196, 62, 2.3, const Color(0xFF7D97A4))
    ..cloud(240, 84, 2.0, const Color(0xFF4E6875))
    ..cloud(150, 118, 1.5, const Color(0xFF7D97A4));

  static void _rain(FlatPen p) {
    for (var i = 0; i < 60; i++) {
      final x = 48 + (i * 47) % 268.0;
      final y = 142 + (i * 31) % 146.0;
      p.line(
        Path()
          ..moveTo(x + 3, y)
          ..lineTo(x, y + 9),
        const Color(0xCCF1F9FE),
        1.2,
      );
    }
    for (final (x, w) in const [(70.0, 34.0), (166.0, 46.0), (262.0, 30.0)]) {
      p.canvas.drawOval(
        Rect.fromLTWH(x, 303, w, 5),
        p.fill(const Color(0xFF6C8B9A)),
      );
    }
  }

  // ---- July: umbrellas down the street.
  static void _umbrellas(FlatPen p) {
    for (var i = 0; i < 34; i++) {
      final x = 48 + (i * 53) % 268.0;
      final y = 134 + (i * 37) % 118.0;
      p.line(
        Path()
          ..moveTo(x + 2.4, y)
          ..lineTo(x, y + 7),
        const Color(0xFFFFFFFF),
        1.1,
      );
    }
    for (final (x, y, s, a, b) in const [
      (72.0, 268.0, 1.0, _orange, Color(0xFFF9B48D)), //
      (120.0, 274.0, 0.9, _marigold, _gold),
      (168.0, 266.0, 1.08, Color(0xFF6B46B8), Color(0xFFAF90E6)),
      (216.0, 275.0, 0.88, Color(0xFFD6447C), Color(0xFFF3A6C0)),
      (264.0, 267.0, 1.02, Color(0xFF1F6C99), Color(0xFF7DB4D6)),
      (304.0, 277.0, 0.8, _orange, Color(0xFFF9B48D)),
    ]) {
      p.rect(x - 0.9, y, 1.8, _ground + 8 - y, const Color(0xFF0B3226));
      p.canvas
        ..save()
        ..translate(x, y)
        ..scale(s)
        ..drawPath(
          Path()
            ..moveTo(-26, 0)
            ..arcToPoint(const Offset(26, 0), radius: const Radius.circular(26))
            ..close(),
          p.fill(a),
        )
        ..drawPath(
          Path()
            ..moveTo(-9, 0)
            ..quadraticBezierTo(-8, -18, 0, -26)
            ..quadraticBezierTo(8, -18, 9, 0)
            ..close(),
          p.fill(b),
        )
        ..restore();
    }
  }

  // ---- August: a rainbow behind the city.
  static void _rainbow(FlatPen p) {
    const bands = [
      Color(0xFFE2574C), Color(0xFFF29A3D), Color(0xFFF7D454), //
      Color(0xFF63B36B), Color(0xFF4A93C9), Color(0xFF7F5FC0),
    ];
    for (final (i, c) in bands.indexed) {
      p.circle(190, 300, 154 - i * 9.0, c);
    }
    p
      ..circle(190, 300, 154 - bands.length * 9.0, const Color(0xFFD5ECF8))
      ..cloud(236, 76, 1.5, const Color(0xFFFFFFFF))
      ..cloud(40, 214, 1.1, const Color(0xFFFFFFFF));
  }

  // ---- September: marigold garlands.
  static void _garlands(FlatPen p) {
    void flower(double x, double y, int i, [double r = 5]) {
      p
        ..circle(x, y, r, i.isEven ? _marigold : _orange)
        ..circle(x, y, r * 0.45, i.isEven ? _orange : _marigold);
    }

    // Three swags across the street, a string hanging where they meet.
    for (var s = 0; s < 3; s++) {
      for (var i = 0; i <= 11; i++) {
        final t = i / 11;
        flower(42 + (s + t) * 92, 140 + 30 * math.sin(math.pi * t), i);
      }
    }
    for (final x in const [42.0, 134.0, 226.0, 318.0]) {
      for (var i = 1; i < 7; i++) {
        flower(x, 140 + i * 9.0, i, 4.4);
      }
      p.canvas.drawPath(
        Path()
          ..moveTo(x, 197)
          ..quadraticBezierTo(x + 7, 208, x, 222)
          ..quadraticBezierTo(x - 7, 208, x, 197),
        p.fill(_leaf),
      );
    }
  }

  // ---- October: diyas along the wall.
  static void _nightStars(FlatPen p) {
    for (final (x, y) in const [
      (205.0, 70.0), (238.0, 132.0), (222.0, 98.0), (300.0, 118.0), //
      (180.0, 136.0), (262.0, 74.0), (74.0, 150.0), (128.0, 142.0),
      (288.0, 92.0),
    ]) {
      p.circle(x, y, 1.5, const Color(0xFFE4D8FF));
    }
  }

  static void _diyas(FlatPen p) {
    for (var i = 0; i < 7; i++) {
      final x = 62 + i * 39.4;
      final s = i.isEven ? 1.0 : 0.84;
      const y = 300.0;
      p.circle(x, y - 16 * s, 15 * s, const Color(0x33FFB547));
      p.canvas
        ..drawPath(
          Path()
            ..moveTo(x, y - 27 * s)
            ..quadraticBezierTo(x + 7 * s, y - 14 * s, x, y - 7 * s)
            ..quadraticBezierTo(x - 7 * s, y - 14 * s, x, y - 27 * s),
          p.fill(const Color(0xFFF6A821)),
        )
        ..drawPath(
          Path()
            ..moveTo(x, y - 20 * s)
            ..quadraticBezierTo(x + 3.4 * s, y - 12 * s, x, y - 8 * s)
            ..quadraticBezierTo(x - 3.4 * s, y - 12 * s, x, y - 20 * s),
          p.fill(_gold),
        )
        ..drawPath(
          Path()
            ..moveTo(x - 15 * s, y - 8 * s)
            ..lineTo(x + 15 * s, y - 8 * s)
            ..quadraticBezierTo(x + 10 * s, y + 5 * s, x, y + 5 * s)
            ..quadraticBezierTo(x - 10 * s, y + 5 * s, x - 15 * s, y - 8 * s),
          p.fill(const Color(0xFFC8642F)),
        );
    }
  }

  // ---- November: fireworks, and lanterns on a line.
  static void _fireworks(FlatPen p) {
    void burst(double x, double y, double r, Color a, Color b) {
      for (var i = 0; i < 12; i++) {
        final t = i * math.pi / 6;
        final c = i.isEven ? a : b;
        p
          ..line(
            Path()
              ..moveTo(x + r * 0.32 * math.cos(t), y + r * 0.32 * math.sin(t))
              ..lineTo(x + r * 0.82 * math.cos(t), y + r * 0.82 * math.sin(t)),
            c,
            1.8,
          )
          ..circle(x + r * math.cos(t), y + r * math.sin(t), 2, c);
      }
    }

    burst(278, 92, 32, _gold, const Color(0xFFF08A56));
    burst(248, 152, 17, const Color(0xFFF7A9C6), _white);
    burst(80, 168, 20, const Color(0xFFA8E6CF), _gold);
  }

  static void _lanterns(FlatPen p) {
    p.line(
      Path()
        ..moveTo(42, 176)
        ..quadraticBezierTo(180, 210, 318, 176),
      const Color(0xFFF7D9E6),
      1,
    );
    for (final (i, x) in const [72.0, 126.0, 180.0, 234.0, 288.0].indexed) {
      final t = (x - 42) / 276;
      final y = 176 + 68 * t * (1 - t) + 4;
      final c = const [_orange, _marigold, Color(0xFFD6447C)][i % 3];
      p
        ..rect(x - 0.5, y - 4, 1, 6, const Color(0xFFF7D9E6))
        ..circle(x, y + 14, 12, c)
        ..rect(x - 6, y + 1, 12, 3, _gold)
        ..rect(x - 6, y + 24, 12, 3, _gold)
        ..rect(x - 3.4, y + 27, 1.2, 10, c)
        ..rect(x - 0.6, y + 27, 1.2, 13, c)
        ..rect(x + 2.2, y + 27, 1.2, 10, c);
      p.canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y + 14), width: 9, height: 22),
        p.fill(_gold.withValues(alpha: 0.7)),
      );
    }
  }

  // ---- December: string lights under a cold moon.
  static void _moonlight(FlatPen p) {
    p.moon(286, 88, 16, _gold, const Color(0xFF17283F));
    for (final (x, y) in const [
      (212.0, 66.0), (240.0, 128.0), (236.0, 98.0), (302.0, 122.0), //
      (250.0, 76.0),
    ]) {
      p.circle(x, y, 1.4, const Color(0xFFDCE9F7));
    }
  }

  static void _stringLights(FlatPen p) {
    for (final (y, drop) in const [(146.0, 30.0), (190.0, 24.0)]) {
      p.line(
        Path()
          ..moveTo(42, y)
          ..quadraticBezierTo(111, y + drop * 2, 180, y + 4)
          ..quadraticBezierTo(249, y + drop * 2, 318, y),
        const Color(0xFFDCE9F7),
        1,
      );
      for (var i = 0; i < 12; i++) {
        final x = 54 + i * 23.0;
        final half = x < 180 ? (x - 42) / 138 : (x - 180) / 138;
        final at =
            y + drop * 4 * half * (1 - half) + (x < 180 ? half : 1 - half) * 4;
        p
          ..rect(x - 0.6, at, 1.2, 4, const Color(0xFFDCE9F7))
          ..circle(
            x,
            at + 6.5,
            3.8,
            [_gold, const Color(0xFFF08A56), const Color(0xFFA8E6CF)][i % 3],
          );
      }
    }
  }
}

/// One month's colours and what's going on in it.
class _Scene {
  const _Scene({
    required this.sky,
    required this.building,
    required this.weekend,
    required this.window,
    required this.street,
    required this.ink,
    required this.stamp,
    this.behind = _nothing,
    this.front = _nothing,
  });

  final Color sky, building, weekend, window, street, ink, stamp;

  /// Drawn before the buildings, and after them.
  final void Function(FlatPen pen) behind, front;

  static void _nothing(FlatPen _) {}
}
