import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import '../../core/format/date.dart';
import '../../widgets/flat_pen.dart';
import 'card_palette.dart';
import 'card_words.dart';
import 'recap.dart';

/// Draws a recap in one design.
typedef RecapDesign =
    void Function(FlatPen pen, Recap recap, CardPalette palette, bool amounts);

/// The eight things a week can look like. They take turns, so the same one
/// comes back every eight weeks, each time in other colours.
abstract final class WeeklyDesigns {
  /// In the order they take turns.
  static const List<RecapDesign> all = [
    _bill, _scorecard, _train, _newspaper, //
    _cinema, _thali, _cassette, _weather,
  ];

  /// What each of [all] is, in the same order: "a train ticket".
  static const looks = [
    'a shop bill', 'a cricket scorecard', 'a train ticket', 'a front page', //
    'a cinema ticket', 'a thali', 'a mixtape', 'a weather report',
  ];

  static const _bold = FontWeight.w600;
  static const _heavy = FontWeight.w700;
  static const _paper = Color(0xFFFFFDF7);
  static const _print = Color(0xFF1E2B25);
  static const _faded = Color(0xFF66736C);

  /// M, T, W… of day [i] of a week.
  static String _letter(int i) => 'MTWTFSS'[i];

  /// How much of the biggest day each day was, 0 to 1.
  static List<double> _parts(Recap r) {
    final most = math.max(1, r.biggestDay.paise);
    return [for (final d in r.days) d.paise / most];
  }

  /// Runs [draw] turned by [degrees] around ([x], [y]).
  static void _turned(
    FlatPen p,
    double degrees,
    double x,
    double y,
    VoidCallback draw,
  ) {
    p.canvas
      ..save()
      ..translate(x, y)
      ..rotate(degrees * math.pi / 180)
      ..translate(-x, -y);
    draw();
    p.canvas.restore();
  }

  // ---- A shop bill: a line per category, a bar per payment.
  static void _bill(FlatPen p, Recap r, CardPalette c, bool amounts) {
    p.rect(0, 0, 360, 640, c.background);
    final (top, rest) = r.split(5);
    final lines = [
      for (final t in top) (t.category.label, t),
      if (rest != null) ('Everything else', rest),
    ];
    final change = comparison(r);
    final notes = [
      ('Payments', groupedCount(r.payments)),
      ('Days without spending', '${r.quietDays}'),
      if (change != null) ('Against last week', change),
    ];
    final height = 280.0 + lines.length * 25 + notes.length * 21;
    final y0 = (544 - height) / 2;
    _turned(p, -1.6, 180, 272, () {
      const x0 = 46.0, x1 = 314.0, teeth = 22, k = (x1 - x0) / teeth;
      final paper = Path()..moveTo(x0, y0);
      for (var i = 0; i < teeth; i++) {
        paper
          ..relativeLineTo(k / 2, -7)
          ..relativeLineTo(k / 2, 7);
      }
      paper.lineTo(x1, y0 + height);
      for (var i = 0; i < teeth; i++) {
        paper
          ..relativeLineTo(-k / 2, 7)
          ..relativeLineTo(-k / 2, -7);
      }
      p.canvas.drawPath(paper..close(), p.fill(_paper));

      p.text(r.title, 180, y0 + 48, 38, _print, align: 0.5, display: true);
      p.text(r.dates, 180, y0 + 68, 11.5, _faded, align: 0.5);
      void rule(double y) => p.dashes(64, 296, y, _faded);
      rule(y0 + 86);
      void head(String t, double x, [double align = 1]) => p.text(
        t,
        x,
        y0 + 106,
        8.5,
        _faded,
        align: align,
        weight: _heavy,
        spacing: 1,
      );
      head('ITEM', 64, 0);
      head('QTY', 206);
      head(amounts ? 'AMOUNT' : 'SHARE', 296);
      var y = y0 + 130;
      for (final (label, t) in lines) {
        p
          ..text(label, 64, y, 15, _print, weight: _bold, max: 116)
          ..text('${t.payments}', 206, y, 15, _print, align: 1)
          ..text(
            amounts ? wholeRupees(t.paise) : shareLabel(t.share),
            296,
            y,
            15,
            _print,
            align: 1,
            weight: _bold,
            max: 74,
          );
        y += 25;
      }
      rule(y - 9);
      y += 13;
      for (final (label, value) in notes) {
        p
          ..text(label, 64, y, 12.5, _faded)
          ..text(value, 296, y, 12.5, _print, align: 1, weight: _bold);
        y += 21;
      }
      rule(y - 7);
      y += 23;
      p.text('Total', 64, y, 24, _print, display: true);
      amounts
          ? p.text(
              wholeRupees(r.paise),
              296,
              y,
              24,
              CardPalette.mint.accent,
              align: 1,
              display: true,
              max: 160,
            )
          : p.text(
              'between me and Savvo',
              296,
              y - 1,
              13,
              CardPalette.mint.accent,
              align: 1,
              weight: _bold,
            );
      rule(y + 18);
      _bars(p, r, y + 32);
      p.text(
        'One bar for every payment, wider for larger ones',
        180,
        y + 94,
        8.6,
        _faded,
        align: 0.5,
      );
    });
  }

  /// A barcode of the week's payments, 212 wide.
  static void _bars(FlatPen p, Recap r, double y) {
    final most = r.amounts.reduce(math.max);
    final widths = [
      for (final a in r.amounts) 1.2 + 7 * math.sqrt(a / math.max(1, most)),
    ];
    final all = widths.fold(0.0, (a, b) => a + b) + 2.4 * (widths.length - 1);
    final k = math.min(2.2, 212 / all);
    var x = 180 - all * k / 2;
    for (final w in widths) {
      p.rect(x, y, w * k, 46, _print);
      x += (w + 2.4) * k;
    }
  }

  // ---- A cricket scorecard: categories bat, days are the innings.
  static void _scorecard(FlatPen p, Recap r, CardPalette c, bool amounts) {
    p.rect(0, 0, 360, 640, c.background);
    p.text('${r.title} scorecard', 28, 58, 13, c.soft, weight: _bold);
    final change = r.change;
    if (change != null && change <= -2) {
      p
        ..text('Won by', 28, 104, 42, c.ink, display: true)
        ..text('${-change}%', 28, 150, 42, c.pop, display: true)
        ..text('That much less spent than last week', 28, 174, 12.5, c.soft);
    } else {
      p
        ..text('An innings of', 28, 104, 42, c.ink, display: true, max: 300)
        ..text(
          count(r.payments, 'payment'),
          28,
          150,
          42,
          c.pop,
          display: true,
          max: 304,
        )
        ..text(r.dates, 28, 174, 12.5, c.soft);
    }
    void head(String t, double x, [double align = 1]) => p.text(
      t,
      x,
      212,
      8.5,
      c.soft,
      align: align,
      weight: _heavy,
      spacing: 1,
    );
    head('BATTING', 28, 0);
    head('PAYMENTS', 240);
    head(amounts ? 'AMOUNT' : 'SHARE', 332);
    final (top, rest) = r.split(4);
    var y = 236.0;
    for (final (i, t) in [...top, ?rest].indexed) {
      p
        ..rect(28, y - 18, 304, 1, c.near)
        ..text(
          i == top.length
              ? 'Everyone else'
              : i == 0
              ? '${t.category.label} *'
              : t.category.label,
          28,
          y,
          15,
          c.ink,
          weight: _bold,
          max: 150,
        )
        ..text('${t.payments}', 240, y, 15, c.ink, align: 1)
        ..text(
          amounts ? wholeRupees(t.paise) : shareLabel(t.share),
          332,
          y,
          15,
          i == 0 ? c.pop : c.ink,
          align: 1,
          weight: _heavy,
          max: 84,
        );
      y += 27;
    }
    p
      ..rect(28, 326, 304, 1, c.near)
      ..text('Day by day', 28, 352, 11.5, c.soft, weight: _bold)
      ..text(
        amounts
            ? '${wholeRupees(r.paise)} in all'
            : r.quietDays > 0
            ? 'W: nothing spent'
            : '',
        332,
        352,
        11.5,
        c.soft,
        align: 1,
        weight: _bold,
      );
    final parts = _parts(r);
    final best = r.days.indexOf(r.biggestDay);
    for (final (i, part) in parts.indexed) {
      final x = 30 + i * 43.6;
      if (r.days[i].payments > 0) {
        p.building(
          x,
          512,
          36,
          16 + 120 * part,
          i == best ? c.accent : c.near,
          i == best ? (c.isDark ? c.deep : c.lit) : c.background,
        );
      } else if (r.isQuiet(i)) {
        p
          ..circle(x + 18, 499, 10, CardPalette.orange)
          ..text(
            'W',
            x + 18,
            503,
            11,
            const Color(0xFFFFFFFF),
            align: 0.5,
            weight: _heavy,
          );
      }
      p.text(
        _letter(i),
        x + 18,
        530,
        11,
        i == best ? c.pop : c.soft,
        align: 0.5,
        weight: _bold,
      );
    }
    p.rect(28, 511, 304, 1.5, c.near);
  }

  // ---- A train ticket: a coach per category, a station per day.
  static void _train(FlatPen p, Recap r, CardPalette c, bool amounts) {
    p.rect(0, 0, 360, 640, c.background);
    p
      ..text(r.dates, 28, 58, 13, c.soft, weight: _bold)
      ..text('${r.title} Express', 28, 100, 40, c.ink, display: true, max: 304)
      ..circle(304, 150, 24, c.lit);
    p.canvas.drawPath(
      Path()
        ..moveTo(0, 214)
        ..quadraticBezierTo(60, 150, 130, 196)
        ..quadraticBezierTo(200, 146, 270, 190)
        ..quadraticBezierTo(320, 166, 360, 190)
        ..lineTo(360, 240)
        ..lineTo(0, 240)
        ..close(),
      p.fill(c.far),
    );
    // The bridge.
    p.rect(0, 240, 360, 5, c.deep);
    for (var x = 8.0; x < 360; x += 43) {
      p.rect(x, 245, 6, 25, c.near);
    }
    // Coaches as long as their part of the week, largest behind the engine.
    final (top, rest) = r.split(4);
    final coaches = [...top, ?rest];
    const gap = 5.0;
    final room = 272 - gap * coaches.length;
    final spare = room - 26 * coaches.length;
    var x = 296.0;
    p.canvas.drawPath(
      Path()
        ..moveTo(296, 234)
        ..lineTo(296, 192)
        ..lineTo(318, 192)
        ..lineTo(338, 214)
        ..lineTo(338, 234)
        ..close(),
      p.fill(c.deep),
    );
    p
      ..rect(304, 199, 11, 12, c.lit)
      ..circle(333, 222, 3, c.lit);
    for (final (i, t) in coaches.indexed) {
      final w = 26 + spare * t.share;
      x -= w + gap;
      p
        ..rect(x + w, 226, gap, 3, c.deep)
        ..rrect(x, 196, w, 38, 3, i.isEven ? c.accent : c.near)
        ..rect(x, 222, w, 3, c.light);
      final fits = math.max(1, (w - 6) ~/ 9);
      final n = math.min(fits, t.payments);
      for (var k = 0; k < n; k++) {
        p.rect(x + (w - n * 9 + 3) / 2 + k * 9, 203, 6, 9, c.lit);
      }
      p
        ..circle(x + 7, 236, 4, c.deep)
        ..circle(x + w - 7, 236, 4, c.deep);
    }
    for (final wheel in const [303.0, 316.0, 330.0]) {
      p.circle(wheel, 236, 4, c.deep);
    }

    // The ticket.
    p.canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTRB(24, 270, 336, 524),
            const Radius.circular(8),
          ),
        ),
        Path()
          ..addOval(Rect.fromCircle(center: const Offset(24, 372), radius: 8))
          ..addOval(Rect.fromCircle(center: const Offset(336, 372), radius: 8)),
      ),
      p.fill(_paper),
    );
    p.dashes(38, 324, 372, _faded);
    final last = r.lastDay;
    p
      ..text('FROM', 44, 292, 8, _faded, weight: _heavy, spacing: 1)
      ..text('Mon ${r.from.day}', 44, 318, 25, _print, display: true)
      ..text('TO', 316, 292, 8, _faded, align: 1, weight: _heavy, spacing: 1)
      ..text(
        '${formatWeekday(last).substring(0, 3)} ${last.day}',
        316,
        318,
        25,
        _print,
        align: 1,
        display: true,
      );
    // Stops, larger where more was spent.
    p.rect(50, 343.2, 260, 1.6, _print);
    for (final (i, part) in _parts(r).indexed) {
      final sx = 50 + i * 260 / 6;
      p.circle(sx, 344, 3.4 + 7 * math.sqrt(part), _print);
      if (part == 0) p.circle(sx, 344, 1.8, _paper);
      p.text(_letter(i), sx, 366, 9, _faded, align: 0.5, weight: _bold);
    }
    var y = 398.0;
    for (final (i, t) in r.categories.take(3).indexed) {
      p
        ..text('Coach ${'ABC'[i]}', 44, y, 12, _faded)
        ..text(t.category.label, 104, y, 15, _print, weight: _bold, max: 130)
        ..text(
          amounts ? wholeRupees(t.paise) : shareLabel(t.share),
          316,
          y,
          15,
          _print,
          align: 1,
          weight: _bold,
          max: 80,
        );
      y += 24;
    }
    p.dashes(44, 316, 458, _faded);
    final change = comparison(r);
    final fields = [
      ('PAYMENTS', groupedCount(r.payments)),
      ('RESTED', count(r.quietDays, 'day')),
      amounts
          ? ('FARE', wholeRupees(r.paise))
          : change != null
          ? ('LAST WEEK', change)
          : ('STATUS', 'On time'),
    ];
    for (final (i, (label, value)) in fields.indexed) {
      final (fx, align) = [(44.0, 0.0), (180.0, 0.5), (316.0, 1.0)][i];
      p
        ..text(
          label,
          fx,
          480,
          8,
          _faded,
          align: align,
          weight: _heavy,
          spacing: 1,
        )
        ..text(
          value,
          fx,
          503,
          19,
          _print,
          align: align,
          display: true,
          max: 100,
        );
    }
  }

  // ---- A newspaper's front page.
  static void _newspaper(FlatPen p, Recap r, CardPalette c, bool amounts) {
    p
      ..rect(0, 0, 360, 640, c.background)
      ..rect(22, 34, 316, 490, _paper);
    p
      ..text(
        'The Weekly Savvo',
        180,
        72,
        33,
        _print,
        align: 0.5,
        display: true,
        max: 288,
      )
      ..rect(36, 84, 288, 1.6, _print)
      ..text(r.title, 36, 98, 9, _print, weight: _bold)
      ..text(r.dates, 324, 98, 9, _print, align: 1, weight: _bold)
      ..rect(36, 105, 288, 0.8, _print);
    final top = r.top;
    p.paragraph(
      '${shareLabel(top.share)} of the week went to '
      '${inSentence(top.category)}',
      36,
      114,
      288,
      29,
      _print,
      display: true,
      leading: 1.12,
      lines: 2,
    );
    // The picture: the week as seven buildings.
    p
      ..rect(36, 188, 288, 156, c.background)
      ..circle(292, 218, 15, c.lit);
    final best = r.days.indexOf(r.biggestDay);
    for (final (i, part) in _parts(r).indexed) {
      final x = 46 + i * 38.6;
      if (r.days[i].payments > 0) {
        p.building(
          x,
          330,
          35,
          18 + 96 * part,
          i == best ? c.accent : c.near,
          i == best ? (c.isDark ? c.deep : c.lit) : c.background,
        );
      } else if (r.isQuiet(i)) {
        _tree(p, x + 17, 330, 0.55, c);
      }
      p.text(_letter(i), x + 17.5, 340.5, 8, c.light, align: 0.5);
    }
    p.rect(36, 330, 288, 14, c.deep);
    for (var i = 0; i < 7; i++) {
      p.text(
        _letter(i),
        63.5 + i * 38.6,
        340.5,
        8.5,
        i == best ? c.lit : c.light,
        align: 0.5,
        weight: _bold,
      );
    }
    p.text(
      '${formatWeekday(r.biggestDay.day)} stood tallest, with '
      '${count(r.biggestDay.payments, 'payment')}.',
      36,
      358,
      9.5,
      _faded,
    );

    final stories = _stories(r, amounts);
    p.rect(180, 372, 0.8, 140, const Color(0xFFD8D3C6));
    for (final (i, (title, body)) in stories.take(4).indexed) {
      final x = i.isEven ? 36.0 : 190.0;
      final y = i < 2 ? 372.0 : 446.0;
      if (i == 2) p.rect(36, 438, 288, 0.8, const Color(0xFFD8D3C6));
      final bottom = p.paragraph(
        title,
        x,
        y,
        134,
        16,
        _print,
        display: true,
        leading: 1.15,
        lines: 2,
      );
      p.paragraph(body, x, bottom + 3, 134, 10, _faded, lines: 2);
    }
  }

  static List<(String, String)> _stories(Recap r, bool amounts) {
    final change = comparison(r);
    final second = r.categories.elementAtOrNull(1);
    final third = r.categories.elementAtOrNull(2);
    final quiet = [
      for (var i = 0; i < r.days.length; i++)
        if (r.isQuiet(i)) formatWeekday(r.days[i].day),
    ];
    return [
      if (amounts)
        (
          '${wholeRupees(r.paise)} in all',
          'In ${count(r.payments, 'payment')} over seven days.',
        ),
      if (change != null)
        (
          change == 'About the same' ? 'No change' : change,
          change == 'About the same'
              ? 'Almost exactly what last week was.'
              : change.endsWith('times')
              ? 'What last week came to.'
              : 'Than the week before.',
        ),
      if (quiet.length == 1)
        ('Quiet ${quiet.first}', 'Not a rupee spent all day.')
      else if (quiet.length > 1)
        ('${quiet.length} quiet days', 'Not a rupee spent on any of them.'),
      if (second != null)
        (
          '${second.category.label} in second place',
          '${count(second.payments, 'payment')}, '
              '${shareLabel(second.share)} of the week.',
        ),
      if (!amounts)
        (
          count(r.payments, 'payment'),
          'Across ${count(r.categories.length, 'category', 'categories')}.',
        ),
      if (third != null)
        (
          '${third.category.label} in third',
          '${count(third.payments, 'payment')}, '
              '${shareLabel(third.share)} of the week.',
        ),
      ('Logged by itself', 'From bank messages, not by hand.'),
      ('No ads inside', 'Savvo only keeps count.'),
    ];
  }

  static void _tree(
    FlatPen p,
    double x,
    double ground,
    double s,
    CardPalette c,
  ) => p
    ..rect(x - 2.5 * s, ground - 34 * s, 5 * s, 34 * s, c.deep)
    ..circle(x - 13 * s, ground - 42 * s, 15 * s, c.accent)
    ..circle(x + 13 * s, ground - 44 * s, 15 * s, c.accent)
    ..circle(x, ground - 58 * s, 19 * s, c.accent)
    ..circle(x + 6 * s, ground - 62 * s, 6 * s, c.near);

  // ---- A cinema ticket: a seat per payment.
  static void _cinema(FlatPen p, Recap r, CardPalette c, bool amounts) {
    p.rect(0, 0, 360, 640, c.background);
    _turned(p, 1.4, 180, 272, () {
      const box = Rect.fromLTRB(36, 32, 324, 520);
      p.canvas.drawPath(
        Path.combine(
          PathOperation.difference,
          Path()
            ..addRRect(RRect.fromRectAndRadius(box, const Radius.circular(12))),
          Path()
            ..addOval(
              Rect.fromCircle(center: const Offset(36, 408), radius: 12),
            )
            ..addOval(
              Rect.fromCircle(center: const Offset(324, 408), radius: 12),
            ),
        ),
        p.fill(_paper),
      );
      p
        ..text(r.title, 58, 66, 12, _faded, weight: _bold)
        ..text(
          formatDateRange(r.from, r.lastDay),
          302,
          66,
          12,
          _faded,
          align: 1,
          weight: _bold,
        )
        ..text('Starring', 58, 96, 13, _faded)
        ..text(
          r.top.category.label,
          57,
          134,
          44,
          _print,
          display: true,
          max: 246,
        );
      final others = r.categories.skip(1).take(3).map((t) => t.category);
      if (others.isNotEmpty) {
        p.text('with ${listed(others)}', 58, 156, 12.5, _faded, max: 244);
      }
      // The screen, then the seats taken.
      p.canvas.drawPath(
        Path()
          ..moveTo(70, 188)
          ..quadraticBezierTo(180, 172, 290, 188)
          ..lineTo(290, 194)
          ..quadraticBezierTo(180, 178, 70, 194)
          ..close(),
        p.fill(_print),
      );
      _seats(p, r, c);
      p
        ..text(
          '${count(r.payments, 'seat')} taken, one for every payment',
          180,
          384,
          11,
          _faded,
          align: 0.5,
        )
        ..dashes(54, 308, 408, _faded);
      final change = comparison(r);
      final rows = [
        (
          'House full on',
          '${formatWeekday(r.biggestDay.day)}, '
              '${count(r.biggestDay.payments, 'payment')}',
        ),
        ('Days without a show', '${r.quietDays}'),
        amounts
            ? ('Tickets came to', wholeRupees(r.paise))
            : change != null
            ? ('Against last week', change)
            : ('Next show', 'Monday'),
      ];
      for (final (i, (label, value)) in rows.indexed) {
        final y = 440 + i * 26.0;
        p
          ..text(label, 58, y, 12.5, _faded)
          ..text(value, 302, y, 13.5, _print, align: 1, weight: _bold);
      }
    });
  }

  /// A seat per payment in rows of ten, one colour per category.
  static void _seats(FlatPen p, Recap r, CardPalette c) {
    final colors = [
      c.isDark ? c.near : c.accent,
      CardPalette.orange,
      const Color(0xFFE9B72F),
    ];
    const other = Color(0xFFB9C1BB);
    final seats = <Color>[
      for (final (i, t) in r.categories.indexed)
        for (var n = 0; n < t.payments; n++) i < 3 ? colors[i] : other,
    ];
    final perRow = switch (seats.length) {
      <= 12 => 6,
      <= 24 => 8,
      <= 50 => 10,
      final n => math.min(24, n ~/ 5 + 1),
    };
    final pitch = math.min(30.0, 236 / perRow);
    final rows = (seats.length / perRow).ceil();
    final y0 = 266 - rows * pitch / 2;
    final s = pitch * 0.74;
    for (final (i, color) in seats.indexed) {
      final row = i ~/ perRow;
      final inRow = math.min(perRow, seats.length - row * perRow);
      final x = 180 + (i % perRow - (inRow - 1) / 2) * pitch;
      final y = y0 + row * pitch;
      // A seat from behind: the back, and an armrest on either side.
      p
        ..rrect(x - s * 0.42, y, s * 0.84, s * 0.92, s * 0.26, color)
        ..rrect(x - s * 0.6, y + s * 0.42, s * 0.14, s * 0.5, s * 0.07, color)
        ..rrect(x + s * 0.46, y + s * 0.42, s * 0.14, s * 0.5, s * 0.07, color);
    }
    // Which colour is whom.
    final legend = [
      for (final (i, t) in r.categories.take(3).indexed)
        (colors[i], t.category.label),
      if (r.categories.length > 3) (other, 'The rest'),
    ];
    final slot = math.min(84.0, 252 / legend.length);
    final left = 180 - slot * legend.length / 2;
    for (final (i, (color, label)) in legend.indexed) {
      final x = left + i * slot;
      p
        ..circle(x + 4, 357, 4, color)
        ..text(label, x + 12, 361, 10.5, _print, weight: _bold, max: slot - 16);
    }
  }

  // ---- A thali: what the week was made of, bowls to scale.
  static void _thali(FlatPen p, Recap r, CardPalette c, bool amounts) {
    p.rect(0, 0, 360, 640, c.background);
    p
      ..text(r.title, 28, 56, 13, c.soft, weight: _bold)
      ..text('My week on a plate', 28, 92, 33, c.ink, display: true, max: 304);
    const cx = 180.0, cy = 248.0, ring = 95.0;
    const steel = Color(0xFFF1F4F2), rim = Color(0xFFD3DAD6);
    p
      ..circle(cx, cy, 139, c.isDark ? c.far : c.near)
      ..circle(cx, cy, 134, rim)
      ..circle(cx, cy, 128, steel);
    final (top, rest) = r.split(6);
    final dishes = [...top, ?rest];
    // Food colours, warm to green, so bowls next to each other differ.
    const foods = [
      Color(0xFFE9B72F), Color(0xFFDB6027), Color(0xFF5C9E54), //
      Color(0xFF9C4A2F), Color(0xFF7A5AC8), Color(0xFFB9C1BB),
    ];
    final bowl = dishes.skip(1).fold(0.0, (m, d) => math.max(m, d.share));
    // One scale for the heap and the bowls: areas compare.
    final k = math.min(
      53 / math.sqrt(dishes.first.share),
      bowl == 0 ? double.infinity : 33 / math.sqrt(bowl),
    );
    final heap = math.max(16.0, k * math.sqrt(dishes.first.share));
    p
      ..circle(cx, cy, heap, foods.first)
      ..text(
        shareLabel(dishes.first.share),
        cx,
        cy + 7,
        19,
        const Color(0xFF3F300B),
        align: 0.5,
        weight: _heavy,
      );
    for (var i = 1; i < dishes.length; i++) {
      final a = -math.pi / 2 + (i - 1) * 2 * math.pi / (dishes.length - 1);
      final x = cx + ring * math.cos(a), y = cy + ring * math.sin(a);
      final radius = math.max(9.0, k * math.sqrt(dishes[i].share));
      p
        ..circle(x, y, radius + 4, rim)
        ..circle(x, y, radius, foods[i]);
      if (radius > 17) {
        p.text(
          shareLabel(dishes[i].share),
          x,
          y + 4.5,
          12.5,
          i == 4 || i == 5 ? _print : const Color(0xFFFFFFFF),
          align: 0.5,
          weight: _heavy,
        );
      }
    }
    for (final (i, t) in dishes.indexed) {
      final x = i.isEven ? 28.0 : 190.0;
      final y = 424 + (i ~/ 2) * 27.0;
      p
        ..circle(x + 5, y - 5, 5.5, foods[i])
        ..text(
          rest != null && i == dishes.length - 1
              ? 'The rest'
              : t.category.label,
          x + 18,
          y,
          14,
          c.ink,
          weight: _bold,
          max: amounts ? 62 : 80,
        )
        ..text(
          amounts ? wholeRupees(t.paise) : shareLabel(t.share),
          x + 142,
          y,
          14,
          c.soft,
          align: 1,
          weight: _bold,
          max: 60,
        );
    }
    p
      ..rect(28, 498, 304, 1, c.near)
      ..text(
        amounts
            ? '${wholeRupees(r.paise)} in ${count(r.payments, 'payment')}'
            : r.quietDays == 0
            ? '${count(r.payments, 'payment')}, some every day'
            : '${count(r.payments, 'payment')}, '
                  '${count(r.quietDays, 'day')} without spending',
        28,
        522,
        13,
        c.ink,
        weight: _bold,
        max: 304,
      );
  }

  // ---- A mixtape: weekdays on one reel, the weekend on the other.
  static void _cassette(FlatPen p, Recap r, CardPalette c, bool amounts) {
    p.rect(0, 0, 360, 640, c.background);
    p
      ..text(r.dates, 28, 56, 13, c.soft, weight: _bold)
      ..text('The ${r.title} mix', 28, 94, 36, c.ink, display: true, max: 304);
    final body = c.isDark ? c.near : c.accent;
    p
      ..rrect(24, 120, 312, 190, 12, body)
      ..rrect(38, 134, 284, 134, 7, _paper)
      ..rect(38, 156, 284, 8, CardPalette.orange)
      ..rect(38, 164, 284, 8, const Color(0xFFE9B72F))
      ..text(
        '${count(r.payments, 'payment')}, one week',
        52,
        150,
        11.5,
        _print,
        weight: _bold,
      )
      ..rrect(82, 184, 196, 66, 33, _print);
    final weekend = [
      for (final d in r.days)
        if (d.day.weekday >= DateTime.saturday) d.paise,
    ].fold(0, (a, b) => a + b);
    final share = weekend / r.paise;
    for (final (x, part) in [(122.0, 1 - share), (238.0, share)]) {
      p
        // Tape on the reel: its area is that side's part of the week.
        ..circle(x, 217, math.sqrt(13 * 13 + (31 * 31 - 13 * 13) * part), body)
        ..circle(x, 217, 13, _paper);
      for (var i = 0; i < 6; i++) {
        final a = i * math.pi / 3;
        p.circle(x + 9.5 * math.cos(a), 217 + 9.5 * math.sin(a), 2, _print);
      }
    }
    p
      ..text(
        'Mon to Fri ${shareLabel(1 - share)}',
        52,
        263,
        10,
        _faded,
        weight: _bold,
      )
      ..text(
        'Weekend ${shareLabel(share)}',
        308,
        263,
        10,
        _faded,
        align: 1,
        weight: _bold,
      );
    p.canvas.drawPath(
      Path()
        ..moveTo(92, 310)
        ..lineTo(104, 280)
        ..lineTo(256, 280)
        ..lineTo(268, 310)
        ..close(),
      p.fill(c.deep.withValues(alpha: 0.32)),
    );
    for (final x in const [36.0, 324.0]) {
      p.circle(x, 298, 3.4, c.deep.withValues(alpha: 0.5));
    }
    final (top, rest) = r.split(5);
    var y = 348.0;
    for (final (i, t) in [...top, ?rest].indexed) {
      p
        ..text('${i + 1}', 28, y, 15, c.soft, weight: _bold)
        ..text(
          i == top.length ? 'Everything else' : t.category.label,
          50,
          y,
          16,
          c.ink,
          weight: _bold,
          max: 150,
        )
        ..text(count(t.payments, 'payment'), 270, y, 12.5, c.soft, align: 1)
        ..text(
          amounts ? wholeRupees(t.paise) : shareLabel(t.share),
          332,
          y,
          16,
          c.ink,
          align: 1,
          weight: _heavy,
          max: 58,
        )
        ..rect(28, y + 11, 304, 1, c.near);
      y += 33;
    }
    p.text(
      amounts
          ? '${wholeRupees(r.paise)} from first track to last'
          : 'Loudest on ${formatWeekday(r.biggestDay.day)}',
      28,
      math.min(y + 2, 526),
      13,
      c.soft,
      weight: _bold,
    );
  }

  // ---- A weather report: a clear day is one without spending.
  static void _weather(FlatPen p, Recap r, CardPalette c, bool amounts) {
    p.rect(0, 0, 360, 640, c.background);
    p
      ..text('${r.title} weather', 28, 56, 13, c.soft, weight: _bold)
      ..text(
        r.top.share >= 0.5
            ? 'Mostly ${inSentence(r.top.category)}'
            : '${r.top.category.label} on top',
        28,
        96,
        36,
        c.ink,
        display: true,
        max: 304,
      )
      ..text(
        'heaviest on ${formatWeekday(r.biggestDay.day)}',
        28,
        128,
        24,
        c.ink,
        display: true,
        max: 304,
      );
    for (final (i, part) in _parts(r).indexed) {
      final y = 176 + i * 46.0;
      final day = r.days[i];
      p
        ..rect(28, y - 26, 304, 1, c.near)
        ..text(
          formatWeekday(day.day).substring(0, 3),
          28,
          y + 2,
          16,
          c.ink,
          weight: _bold,
        );
      if (!r.known[i]) {
        p.text('Before Savvo', 128, y + 2, 14, c.soft);
        continue;
      }
      final (sky, word) = switch (part) {
        0 => (0, 'Clear, nothing spent'),
        < 0.15 => (1, 'Mostly sunny'),
        < 0.4 => (2, 'Cloudy'),
        < 0.8 => (3, 'Showers'),
        _ => (4, 'Downpour'),
      };
      _sky(p, 98, y - 3, sky, c);
      p.text(word, 128, y + 2, 14, c.ink);
      if (day.payments > 0) {
        p.text(
          amounts ? wholeRupees(day.paise) : count(day.payments, 'payment'),
          332,
          y + 2,
          14,
          i == r.days.indexOf(r.biggestDay) ? c.pop : c.soft,
          align: 1,
          weight: _bold,
        );
      }
    }
    final change = comparison(r);
    p
      ..rect(28, 472, 304, 1, c.near)
      ..text(
        [
          if (amounts) wholeRupees(r.paise) else count(r.payments, 'payment'),
          if (r.quietDays > 0) count(r.quietDays, 'clear day'),
        ].join(', '),
        28,
        500,
        15,
        c.ink,
        weight: _bold,
      );
    p.text(
      change == null
          ? r.dates
          : change == 'About the same'
          ? 'About the same as the week before'
          : change.endsWith('times')
          ? '$change the week before'
          : '$change than the week before',
      28,
      521,
      13,
      c.soft,
    );
  }

  /// Sun, cloud and rain; [level] from clear (0) to a downpour (4).
  static void _sky(FlatPen p, double x, double y, int level, CardPalette c) {
    final sun = c.isDark || c == CardPalette.butter
        ? (c.isDark ? c.lit : CardPalette.orange)
        : const Color(0xFFF6B73C);
    if (level < 2) p.circle(x, y, level == 0 ? 11 : 9.5, sun);
    if (level == 0) {
      for (var i = 0; i < 8; i++) {
        final a = i * math.pi / 4;
        p.line(
          Path()
            ..moveTo(x + 14 * math.cos(a), y + 14 * math.sin(a))
            ..lineTo(x + 17 * math.cos(a), y + 17 * math.sin(a)),
          sun,
          2,
        );
      }
      return;
    }
    final cloud = level < 3 ? c.light : (c.isDark ? c.near : c.soft);
    final cy = level > 2 ? y - 11 : y - 6;
    p.cloud(x - 18, cy, level == 1 ? 0.6 : 0.76, cloud);
    if (level < 3) return;
    for (var i = 0; i < (level == 3 ? 3 : 5); i++) {
      final dx = x - 12 + i * (level == 3 ? 9.0 : 6.0);
      p.line(
        Path()
          ..moveTo(dx + 3, y + 8)
          ..lineTo(dx, y + 15),
        c.isDark ? c.light : c.accent,
        2,
      );
    }
  }
}
