import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../../core/format/currency.dart';
import '../../../core/format/date.dart';
import '../../../core/theme/theme.dart';
import '../../../data/transaction_store.dart';
import '../../../widgets/animated_rupees.dart';
import '../../../widgets/savvo_mark.dart';
import '../../../widgets/skyline.dart';
import '../../intro/launch_keys.dart';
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
  late List<double> _toHeights = SkylineData.heightsOf(widget.days);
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

  @override
  void initState() {
    super.initState();
    _rise.forward();
  }

  @override
  void didUpdateWidget(MonthSkyline old) {
    super.didUpdateWidget(old);
    final next = SkylineData.heightsOf(widget.days);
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
    final eased = SkylinePainter.risen(i, _toHeights.length, t);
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
                      KeyedSubtree(
                        key: LaunchKeys.logo,
                        child: const SavvoLogo(size: 32, onSky: true),
                      ),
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
                      painter: _SunPainter(
                        at: _sun,
                        days: widget.days.length,
                        up: Curves.easeOutCubic.transform(_rise.value),
                        moon: dark,
                        color: c(SavvoColors.sunMoon),
                      ),
                      foregroundPainter: SkylinePainter(
                        heights: [
                          for (var i = 0; i < widget.days.length; i++)
                            _heightAt(i, _rise.value),
                        ],
                        payments: [for (final d in widget.days) d.payments],
                        today: _today,
                        lit: {_selected},
                        building: c(SavvoColors.building),
                        buildingLit: c(SavvoColors.buildingLit),
                        window: c(SavvoColors.sky),
                        windowLit: c(SavvoColors.windowLit),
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

/// Draws the sun, or the moon, over the day being looked at.
class _SunPainter extends CustomPainter {
  _SunPainter({
    required this.at,
    required this.days,
    required this.up,
    required this.moon,
    required this.color,
  });

  /// The day it stands over, between two while it glides.
  final double at;
  final int days;

  /// How far it has risen, 0 to 1.
  final double up;
  final bool moon;
  final Color color;

  static const _radius = 22.0;

  @override
  void paint(Canvas canvas, Size size) {
    final slot = size.width / days;
    final t = (at + 0.5) / days;
    const r = _radius;
    final x = ((at + 0.5) * slot + 30).clamp(r + 14, size.width - r - 14);
    // Low at both ends of the month, high in the middle; rises once.
    final y = r + 10 + (1 - math.sin(math.pi * t)) * 34 + (1 - up) * 80;
    final paint = Paint()..color = color.withValues(alpha: up);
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
  bool shouldRepaint(_SunPainter old) =>
      old.at != at ||
      old.days != days ||
      old.up != up ||
      old.moon != moon ||
      old.color != color;
}
