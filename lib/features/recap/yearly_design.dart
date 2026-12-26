import 'dart:math' as math;

import 'package:flutter/cupertino.dart';

import '../../core/format/date.dart';
import '../../widgets/flat_pen.dart';
import 'card_palette.dart';
import 'card_words.dart';
import 'recap.dart';

/// The year as a film poster: its months as the skyline, its categories as
/// the cast. Other colours every year.
abstract final class YearlyDesign {
  static const _bold = FontWeight.w600;

  /// Draws the poster of [r].
  static void paint(FlatPen p, Recap r, CardPalette c, bool amounts) {
    p.rect(0, 0, 360, 640, c.background);
    p.text(
      '${r.isOver ? 'A year' : 'The year so far,'} in '
      '${count(r.payments, 'payment')}',
      180,
      48,
      13.5,
      c.soft,
      align: 0.5,
      weight: _bold,
    );
    p
      // Rises behind the city, clear of the figures.
      ..circle(180, 262, 98, c.isDark ? c.lit : c.far)
      ..text(
        r.title,
        180,
        152,
        118,
        c.ink,
        align: 0.5,
        display: true,
        spacing: -2,
      );

    final months = r.months;
    final most = math.max(1, months.reduce(math.max));
    final best = months.indexOf(most);
    final known = {
      for (final (i, d) in r.days.indexed)
        if (r.known[i]) d.day.month - 1,
    };
    for (final (i, m) in months.indexed) {
      final x = 20 + i * 26.8;
      if (m > 0) {
        p.building(
          x,
          398,
          25,
          20 + 184 * (m / most),
          i == best
              ? c.accent
              : i.isEven
              ? c.near
              : Color.lerp(c.near, c.far, 0.5)!,
          i == best ? (c.isDark ? c.deep : c.lit) : c.background,
        );
      }
      p.rect(x, 394, 25, 4, c.near);
    }
    p.rect(0, 398, 360, 20, c.deep);
    for (var i = 0; i < 12; i++) {
      p.text(
        'JFMAMJJASOND'[i],
        32.5 + i * 26.8,
        412,
        10,
        i == best ? const Color(0xFFFFE796) : c.light,
        align: 0.5,
        weight: _bold,
      );
    }

    p
      ..text('Starring', 180, 440, 12, c.soft, align: 0.5, weight: _bold)
      ..text(
        listed(r.categories.take(3).map((t) => t.category)),
        180,
        466,
        24,
        c.ink,
        align: 0.5,
        display: true,
        max: 320,
      );
    final guest = r.categories.elementAtOrNull(3);
    // The quietest of the months logged from start to end.
    int? quietest;
    for (final m in known) {
      final whole =
          m != known.reduce(math.min) && (r.isOver || m != r.now.month - 1);
      if (!whole || m == best || months[m] == 0) continue;
      if (quietest == null || months[m] < months[quietest]) quietest = m;
    }
    String month(int m) => formatMonth(DateTime(2026, m + 1));
    final credits = [
      if (r.quietDays > 0)
        r.longestQuiet > 1
            ? 'With ${count(r.quietDays, 'day')} without spending, '
                  '${r.longestQuiet} of them in a row'
            : 'With ${count(r.quietDays, 'day')} without spending',
      if (known.length > 1)
        quietest == null
            ? 'Biggest month ${month(best)}'
            : 'Biggest month ${month(best)}, quietest ${month(quietest)}',
      if (amounts)
        'Made for ${wholeRupees(r.paise)}'
      else if (guest != null)
        'Guest appearance by ${guest.category.label}, '
            '${count(guest.payments, 'time')}',
    ];
    for (final (i, line) in credits.indexed) {
      p.text(
        line,
        180,
        489 + i * 16.5,
        11,
        i == credits.length - 1 && amounts ? c.pop : c.soft,
        align: 0.5,
        weight: _bold,
        max: 324,
      );
    }
  }
}
