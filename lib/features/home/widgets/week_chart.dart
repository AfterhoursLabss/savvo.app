import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../../core/format/currency.dart';
import '../../../core/format/date.dart';
import '../../../core/theme/theme.dart';
import '../../../data/transaction_store.dart';
import '../../../widgets/animated_rupees.dart';

/// Card with one bar per day for the last 7 days. Tap a bar, or drag across
/// the chart, to see that day's total; today is selected to begin with.
///
/// Bars grow in when the card first appears and glide to new heights when
/// spending changes.
class WeekChart extends StatefulWidget {
  /// Creates the chart for [days] (oldest first) relative to [now].
  const WeekChart({super.key, required this.days, required this.now});

  /// One entry per day, oldest first.
  final List<DaySpend> days;

  /// Current time, for "Today" labels.
  final DateTime now;

  @override
  State<WeekChart> createState() => _WeekChartState();
}

class _WeekChartState extends State<WeekChart> {
  late int _selected = widget.days.length - 1;

  static const _weekdayInitials = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  void _selectAt(double dx, double width) {
    final n = widget.days.length;
    final i = (dx / (width / n)).floor().clamp(0, n - 1);
    if (i != _selected) {
      HapticFeedback.selectionClick();
      setState(() => _selected = i);
    }
  }

  @override
  Widget build(BuildContext context) {
    final days = widget.days;
    final max = days.fold(1, (m, d) => d.paise > m ? d.paise : m);
    final total = days.fold(0, (sum, d) => sum + d.paise);
    final selected = days[_selected];
    final accent = CupertinoDynamicColor.resolve(SavvoColors.deepMint, context);
    final track = CupertinoDynamicColor.resolve(SavvoColors.track, context);
    // In dark mode Deep Mint resolves to mint, so dim the other bars to keep
    // the selected day standing out.
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final idle = dark
        ? SavvoColors.mint.withValues(alpha: 0.32)
        : SavvoColors.mint;

    return Container(
      padding: const EdgeInsets.all(SavvoSpacing.md),
      decoration: BoxDecoration(
        color: CupertinoDynamicColor.resolve(SavvoColors.card, context),
        borderRadius: BorderRadius.circular(SavvoRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      child: Text(
                        formatDayLabel(selected.day, widget.now),
                        key: ValueKey(_selected),
                        style: SavvoText.caption.resolve(context),
                      ),
                    ),
                    AnimatedRupees(
                      paise: selected.paise,
                      duration: const Duration(milliseconds: 350),
                      style: SavvoText.title.resolve(context),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Last 7 days',
                    style: SavvoText.caption.resolve(context),
                  ),
                  Text(
                    formatRupees(total),
                    style: SavvoText.secondary
                        .copyWith(fontWeight: FontWeight.w600)
                        .resolve(context),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: SavvoSpacing.md),
          LayoutBuilder(
            builder: (context, constraints) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) =>
                  _selectAt(d.localPosition.dx, constraints.maxWidth),
              onHorizontalDragUpdate: (d) =>
                  _selectAt(d.localPosition.dx, constraints.maxWidth),
              child: SizedBox(
                height: 110,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final (i, d) in days.indexed)
                      Expanded(
                        child: Semantics(
                          label:
                              '${formatDayLabel(d.day, widget.now)}: '
                              '${formatRupees(d.paise)}',
                          selected: i == _selected,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: TweenAnimationBuilder<double>(
                                    tween: Tween(begin: 0, end: d.paise / max),
                                    duration: Duration(
                                      milliseconds: 500 + i * 60,
                                    ),
                                    curve: Curves.easeOutCubic,
                                    builder: (context, f, _) =>
                                        FractionallySizedBox(
                                          heightFactor: f.clamp(0.04, 1.0),
                                          child: AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 200,
                                            ),
                                            width: i == _selected ? 22 : 18,
                                            decoration: BoxDecoration(
                                              color: i == _selected
                                                  ? accent
                                                  : d.paise == 0
                                                  ? track
                                                  : idle,
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                          ),
                                        ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: SavvoSpacing.xs),
                              AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 200),
                                style: SavvoText.caption
                                    .copyWith(
                                      fontWeight: i == _selected
                                          ? FontWeight.w700
                                          : FontWeight.w400,
                                      color: i == _selected ? accent : null,
                                    )
                                    .resolve(context),
                                child: Text(
                                  _weekdayInitials[d.day.weekday - 1],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
