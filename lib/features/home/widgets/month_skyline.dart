import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../../core/format/currency.dart';
import '../../../core/format/date.dart';
import '../../../core/theme/theme.dart';
import '../../../data/transaction_store.dart';
import '../../../widgets/animated_rupees.dart';
import '../../../widgets/savvo_mark.dart';
import '../../tour/progress_sheet.dart';
import '../../tour/tour_keys.dart';

/// "₹1,050 today, in 3 payments", "Nothing spent on Sat, 13 Dec": what the
/// skyline says about [day].
String skylineSentence(DaySpend day, DateTime now) {
  final label = formatDayLabel(day.day, now);
  final when = switch (label) {
    'Today' => 'today',
    'Yesterday' => 'yesterday',
    _ => 'on $label',
  };
  if (day.payments == 0) return 'Nothing spent $when';
  final payments = day.payments == 1
      ? 'one payment'
      : '${day.payments} payments';
  return '${formatRupees(day.paise)} $when, in $payments';
}

/// The top of Home: the month's total under a flat sky, and the month itself
/// as a skyline. Every day is a building, as tall as what was spent, with a
/// window per payment; days still to come are open sky. The sun (a moon in
/// dark mode) stands over the day being looked at, today to begin with.
/// Tap or drag across the skyline to look at another day.
class MonthSkyline extends StatefulWidget {
  /// Creates the hero.
  const MonthSkyline({
    super.key,
    required this.title,
    required this.spentPaise,
    required this.days,
    required this.now,
    this.showXp = true,
  });

  /// The month: "December", or "25 Nov – 24 Dec" from a salary day.
  final String title;

  /// Spent this month, in paise.
  final int spentPaise;

  /// Every day of the month, oldest first, days to come included.
  final List<DaySpend> days;

  /// Current time.
  final DateTime now;

  /// Whether to show the XP (hidden until the tour is done).
  final bool showXp;

  /// Height of the drawn part.
  static const skylineHeight = 224.0;

  @override
  State<MonthSkyline> createState() => _MonthSkylineState();
}

class _MonthSkylineState extends State<MonthSkyline>
    with TickerProviderStateMixin {
  /// Day being looked at; null follows today.
  int? _picked;

  /// Buildings rising: on first show, and to new heights when spending
  /// changes.
  late final AnimationController _rise = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  /// The sun gliding to the picked day.
  late final AnimationController _glide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    value: 1,
  );

  late List<double> _fromHeights = List.filled(widget.days.length, 0);
  late List<double> _toHeights = _heights(widget.days);
  late double _sunFrom = _today.toDouble();

  int get _today {
    final n = widget.now;
    final i = widget.days.indexWhere(
      (d) => d.day == DateTime(n.year, n.month, n.day),
    );
    return i == -1 ? widget.days.length - 1 : i;
  }

  int get _selected => _picked ?? _today;

  double get _sun =>
      _sunFrom +
      (_selected - _sunFrom) * Curves.easeOutCubic.transform(_glide.value);

  /// Each day's height, 0 to 1. Softened, so one rent payment doesn't
  /// flatten every other day; the exact amount is a tap away.
  static List<double> _heights(List<DaySpend> days) {
    final most = days.fold(1, (m, d) => math.max(m, d.paise));
    return [for (final d in days) math.pow(d.paise / most, 0.62).toDouble()];
  }

  @override
  void initState() {
    super.initState();
    _rise.forward();
  }

  @override
  void didUpdateWidget(MonthSkyline old) {
    super.didUpdateWidget(old);
    final next = _heights(widget.days);
    if (old.days.length != next.length ||
        old.days.first.day != widget.days.first.day) {
      // A new month: start over.
      _picked = null;
      _sunFrom = _today.toDouble();
      _fromHeights = List.filled(next.length, 0);
      _toHeights = next;
      _rise.forward(from: 0);
    } else if (!_same(next, _toHeights)) {
      _fromHeights = [
        for (var i = 0; i < next.length; i++) _heightAt(i, _rise.value),
      ];
      _toHeights = next;
      _rise.forward(from: 0);
    }
  }

  static bool _same(List<double> a, List<double> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Height of day [i] at [t] of the rise; later days start a little later.
  double _heightAt(int i, double t) {
    final start = i / _toHeights.length * 0.45;
    final local = ((t - start) / 0.55).clamp(0.0, 1.0);
    final eased = Curves.easeOutCubic.transform(local);
    return _fromHeights[i] + (_toHeights[i] - _fromHeights[i]) * eased;
  }

  @override
  void dispose() {
    _rise.dispose();
    _glide.dispose();
    super.dispose();
  }

  void _pick(int i) {
    final day = i.clamp(0, _today);
    if (day == _selected) return;
    HapticFeedback.selectionClick();
    final from = _sun;
    setState(() {
      _sunFrom = from;
      _picked = day == _today ? null : day;
    });
    _glide.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    Color c(Color color) => CupertinoDynamicColor.resolve(color, context);
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final onSky = c(SavvoColors.onSky);
    final day = widget.days[_selected];
    final sentence = skylineSentence(day, widget.now);

    return ColoredBox(
      color: c(SavvoColors.sky),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                SavvoSpacing.lg,
                SavvoSpacing.xs,
                SavvoSpacing.lg,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.title,
                          style: SavvoText.secondary.copyWith(
                            color: onSky,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (widget.showXp) const XpChip(),
                      const SizedBox(width: SavvoSpacing.sm),
                      SavvoLogo(size: 32, onMint: !dark),
                    ],
                  ),
                  const SizedBox(height: SavvoSpacing.lg),
                  Text(
                    'Spent so far',
                    style: SavvoText.body.copyWith(
                      color: c(SavvoColors.onSkySecondary),
                    ),
                  ),
                  RupeeFigure(
                    paise: widget.spentPaise,
                    style: SavvoText.amountHero.copyWith(
                      fontSize: 80,
                      height: 1.05,
                      letterSpacing: -3,
                      color: onSky,
                    ),
                  ),
                  const SizedBox(height: SavvoSpacing.xxs),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 160),
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.centerLeft,
                      children: [...previous, ?current],
                    ),
                    child: Text(
                      sentence,
                      key: ValueKey(sentence),
                      style: SavvoText.body.copyWith(
                        fontSize: 16,
                        color: onSky,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: SavvoSpacing.xs),
                ],
              ),
            ),
          ),
          Semantics(
            key: TourKeys.summary,
            container: true,
            label: 'Spending by day',
            value: sentence,
            increasedValue: _selected < _today
                ? skylineSentence(widget.days[_selected + 1], widget.now)
                : null,
            decreasedValue: _selected > 0
                ? skylineSentence(widget.days[_selected - 1], widget.now)
                : null,
            onIncrease: _selected < _today ? () => _pick(_selected + 1) : null,
            onDecrease: _selected > 0 ? () => _pick(_selected - 1) : null,
            child: LayoutBuilder(
              builder: (context, box) {
                int dayAt(Offset p) =>
                    (p.dx / box.maxWidth * widget.days.length).floor();
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (d) => _pick(dayAt(d.localPosition)),
                  onHorizontalDragStart: (d) => _pick(dayAt(d.localPosition)),
                  onHorizontalDragUpdate: (d) => _pick(dayAt(d.localPosition)),
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_rise, _glide]),
                    builder: (context, _) => CustomPaint(
                      size: Size(box.maxWidth, MonthSkyline.skylineHeight),
                      painter: _SkylinePainter(
                        heights: [
                          for (var i = 0; i < widget.days.length; i++)
                            _heightAt(i, _rise.value),
                        ],
                        payments: [for (final d in widget.days) d.payments],
                        today: _today,
                        selected: _selected,
                        sun: _sun,
                        sunUp: Curves.easeOutCubic.transform(_rise.value),
                        moon: dark,
                        building: c(SavvoColors.building),
                        lit: c(SavvoColors.buildingLit),
                        window: c(SavvoColors.sky),
                        windowLit: c(SavvoColors.windowLit),
                        sunColor: c(SavvoColors.sunMoon),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Draws the sun or moon, then a building per day in front of it.
class _SkylinePainter extends CustomPainter {
  _SkylinePainter({
    required this.heights,
    required this.payments,
    required this.today,
    required this.selected,
    required this.sun,
    required this.sunUp,
    required this.moon,
    required this.building,
    required this.lit,
    required this.window,
    required this.windowLit,
    required this.sunColor,
  });

  final List<double> heights;
  final List<int> payments;
  final int today;
  final int selected;
  final double sun;
  final double sunUp;
  final bool moon;
  final Color building;
  final Color lit;
  final Color window;
  final Color windowLit;
  final Color sunColor;

  /// An empty lot: a day with no spending, or one still to come.
  static const _lot = 5.0;

  /// The smallest building, tall enough for a window.
  static const _smallest = 26.0;

  /// Room left above the tallest building for the sun.
  static const _headroom = 40.0;

  static const _sunRadius = 22.0;

  @override
  void paint(Canvas canvas, Size size) {
    final slot = size.width / heights.length;
    final paint = Paint()..isAntiAlias = true;
    _paintSun(canvas, size, slot, paint);

    final tallest = size.height - _headroom - _smallest;
    final k = (slot / 12.6).clamp(0.8, 2.0);
    for (final (i, h) in heights.indexed) {
      final x = i * slot;
      final height = h == 0
          ? _lot
          : _smallest * math.min(1, h * 8) + h * tallest;
      final isLit = i == selected;
      paint.color = isLit
          ? lit
          : i > today
          ? building.withValues(alpha: 0.55)
          : building;
      final top = size.height - math.max(_lot, height);
      canvas.drawRect(
        Rect.fromLTRB(x, top, x + slot - (i > today ? 0 : 1.2), size.height),
        paint,
      );
      if (h == 0) continue;
      paint.color = isLit ? windowLit : window.withValues(alpha: 0.75);
      _paintWindows(canvas, x, top, size.height, slot, k, payments[i], paint);
    }
  }

  /// A window per payment, two to a floor, as many as fit.
  void _paintWindows(
    Canvas canvas,
    double x,
    double top,
    double bottom,
    double slot,
    double k,
    int count,
    Paint paint,
  ) {
    final w = 2.8 * k, h = 5.0 * k, gap = 1.4 * k, floor = 9.0 * k;
    final left = x + (slot - 1.2 - 2 * w - gap) / 2;
    for (var n = 0; n < count; n++) {
      final y = top + 7 * k + (n ~/ 2) * floor;
      if (y + h > bottom - 3) return;
      canvas.drawRect(
        Rect.fromLTWH(left + (n % 2) * (w + gap), y, w, h),
        paint,
      );
    }
  }

  void _paintSun(Canvas canvas, Size size, double slot, Paint paint) {
    final t = (sun + 0.5) / heights.length;
    const r = _sunRadius;
    final x = ((sun + 0.5) * slot + 30).clamp(r + 14, size.width - r - 14);
    // Low at both ends of the month, high in the middle; rises once.
    final y = r + 10 + (1 - math.sin(math.pi * t)) * 34 + (1 - sunUp) * 80;
    paint.color = sunColor.withValues(alpha: sunUp);
    final disc = Path()
      ..addOval(Rect.fromCircle(center: Offset(x.toDouble(), y), radius: r));
    canvas.drawPath(
      moon
          ? Path.combine(
              PathOperation.difference,
              disc,
              Path()..addOval(
                Rect.fromCircle(
                  center: Offset(x + 10, y - 7),
                  radius: r * 0.86,
                ),
              ),
            )
          : disc,
      paint,
    );
  }

  @override
  bool shouldRepaint(_SkylinePainter old) => true;
}
