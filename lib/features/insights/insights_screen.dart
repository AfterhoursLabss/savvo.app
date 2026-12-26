import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/format/currency.dart';
import '../../core/theme/theme.dart';
import '../../data/app_scope.dart';
import '../../data/settings_store.dart';
import '../../data/models/category.dart';
import '../../data/transaction_store.dart';
import '../../widgets/animated_rupees.dart';
import '../../widgets/category_glyph.dart';
import '../../widgets/ruled_section.dart';
import '../../widgets/pressable.dart';
import '../../widgets/sliver_bottom_inset.dart';
import '../../widgets/transaction_row.dart';
import '../activity/transaction_detail_screen.dart';
import '../recap/recaps_screen.dart';
import 'report_period.dart';
import '../unlocks/unlock_flow.dart';
import '../unlocks/unlocks.dart';

/// Insights tab: total spent this week, month or year (counts to the new
/// value when the period changes), how it compares with the previous
/// period, and a bar per category. Tap a category to see its payments.
///
/// The two-sentence AI summary and "Ask" arrive in build step 4.
class InsightsScreen extends StatefulWidget {
  /// Creates the Insights tab.
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  ReportPeriod _period = ReportPeriod.month;
  Category? _expanded;

  /// Steps back from the current period (0 = this week/month/year).
  int _offset = 0;

  /// Direction of the last step, for the slide animation.
  int _direction = 0;

  void _step(int by) {
    final next = _offset + by;
    if (next > 0) return;
    HapticFeedback.selectionClick();
    setState(() {
      _direction = by;
      _offset = next;
      _expanded = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final cycle = SettingsScope.of(context).cycle;
    final historyOpen = isUnlocked(context, Unlock.insightsHistory);
    final noun = _period == ReportPeriod.month ? cycle.noun : _period.name;
    final anchor = _period.shift(store.now, _offset, cycle: cycle);
    final (from, to) = _period.rangeAround(anchor, cycle: cycle);
    final (prevFrom, prevTo) = _period.previousRangeAround(
      anchor,
      cycle: cycle,
    );
    final title = _period.title(anchor, store.now, cycle: cycle);
    final totals = store.totalsByCategory(from, to);
    final total = totals.fold(0, (sum, t) => sum + t.amountPaise);
    final previous = store
        .totalsByCategory(prevFrom, prevTo)
        .fold(0, (sum, t) => sum + t.amountPaise);

    return CupertinoPageScaffold(
      child: CustomScrollView(
        slivers: [
          const CupertinoSliverNavigationBar(largeTitle: Text('Insights')),
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: SavvoSpacing.lg,
              vertical: SavvoSpacing.xs,
            ),
            sliver: SliverList.list(
              children: [
                CupertinoSlidingSegmentedControl<ReportPeriod>(
                  backgroundColor: SavvoColors.card,
                  thumbColor: SavvoColors.thumb,
                  groupValue: _period,
                  onValueChanged: (p) {
                    if (p == null) return;
                    if (p != ReportPeriod.month && !historyOpen) {
                      showLockedSheet(context, Unlock.insightsHistory);
                      return;
                    }
                    HapticFeedback.selectionClick();
                    setState(() {
                      _period = p;
                      _offset = 0;
                      _expanded = null;
                    });
                  },
                  children: {
                    for (final p in ReportPeriod.values)
                      p: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: SavvoSpacing.xs - 2,
                        ),
                        child: p == ReportPeriod.month || historyOpen
                            ? Text(p.label)
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    CupertinoIcons.lock_fill,
                                    size: 12,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(p.label),
                                ],
                              ),
                      ),
                  },
                ),
                const SizedBox(height: SavvoSpacing.md),
                _PeriodNavigator(
                  title: title,
                  canGoForward: _offset < 0,
                  onBack: historyOpen
                      ? () => _step(-1)
                      : () => showLockedSheet(context, Unlock.insightsHistory),
                  onForward: () => _step(1),
                  onToday: _offset == 0
                      ? null
                      : () => setState(() {
                          _direction = 1;
                          _offset = 0;
                        }),
                ),
                const SizedBox(height: SavvoSpacing.md),
                // Swipe left/right anywhere on the numbers to change period.
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragEnd: (d) {
                    final v = d.primaryVelocity ?? 0;
                    if (v > 250) _step(-1);
                    if (v < -250) _step(1);
                  },
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    // Keep the numbers left-aligned while they slide.
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.topLeft,
                      children: [...previous, ?current],
                    ),
                    transitionBuilder: (child, a) {
                      final incoming =
                          child.key == ValueKey('$_period$_offset');
                      final dx = (incoming ? 0.12 : -0.12) * -_direction;
                      return FadeTransition(
                        opacity: a,
                        child: SlideTransition(
                          position: Tween(
                            begin: Offset(dx, 0),
                            end: Offset.zero,
                          ).animate(a),
                          child: child,
                        ),
                      );
                    },
                    child: Column(
                      key: ValueKey('$_period$_offset'),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _offset == 0
                              ? 'Spent this $noun'
                              : title.startsWith('Last')
                              ? 'Spent ${title.toLowerCase()}'
                              : 'Spent in $title',
                          style: SavvoText.secondary.resolve(context),
                        ),
                        RupeeFigure(paise: total, style: SavvoText.amountHero),
                        _Comparison(
                          current: total,
                          previous: previous,
                          label: _offset == 0
                              ? 'last $noun'
                              : 'the $noun before',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: SavvoSpacing.xl),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: totals.isEmpty
                      ? Text(
                          _offset == 0
                              ? 'Nothing spent in this period yet.'
                              : 'Nothing spent in $title.',
                          key: const ValueKey('empty'),
                          style: SavvoText.secondary.resolve(context),
                        )
                      : _CategoryBars(
                          key: ValueKey('$_period$_offset'),
                          totals: totals,
                          total: total,
                          expanded: _expanded,
                          from: from,
                          to: to,
                          onToggle: (c) => setState(
                            () => _expanded = _expanded == c ? null : c,
                          ),
                        ),
                ),
              ],
            ),
          ),
          SliverToBoxAdapter(
            child: RuledSection(
              header: const Text('Look back'),
              children: [
                CupertinoListTile(
                  title: const Text('Recaps'),
                  trailing: const CupertinoListTileChevron(),
                  onTap: () => Navigator.of(context).push(
                    CupertinoPageRoute<void>(
                      builder: (_) => const RecapsScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SliverBottomInset(),
        ],
      ),
    );
  }
}

/// "‹  October 2026  ›" with a "Today" shortcut back to the current period.
class _PeriodNavigator extends StatelessWidget {
  const _PeriodNavigator({
    required this.title,
    required this.canGoForward,
    required this.onBack,
    required this.onForward,
    required this.onToday,
  });

  final String title;
  final bool canGoForward;
  final VoidCallback onBack;
  final VoidCallback onForward;
  final VoidCallback? onToday;

  @override
  Widget build(BuildContext context) {
    final accent = CupertinoDynamicColor.resolve(SavvoColors.deepMint, context);
    final muted = CupertinoDynamicColor.resolve(SavvoColors.track, context);
    Widget arrow(IconData icon, String label, VoidCallback? onTap) =>
        CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: const Size.square(SavvoSpacing.minTapTarget),
          onPressed: onTap,
          child: Icon(
            icon,
            semanticLabel: label,
            color: onTap == null ? muted : accent,
          ),
        );

    return Container(
      decoration: BoxDecoration(
        color: CupertinoDynamicColor.resolve(SavvoColors.card, context),
        borderRadius: BorderRadius.circular(SavvoRadius.pill),
      ),
      child: Row(
        children: [
          arrow(CupertinoIcons.chevron_left, 'Previous', onBack),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                title,
                key: ValueKey(title),
                textAlign: TextAlign.center,
                style: SavvoText.body
                    .copyWith(fontWeight: FontWeight.w600)
                    .resolve(context),
              ),
            ),
          ),
          if (onToday != null)
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: SavvoSpacing.xs),
              minimumSize: const Size.square(SavvoSpacing.minTapTarget),
              onPressed: onToday,
              child: const Text('Today', style: TextStyle(fontSize: 15)),
            ),
          arrow(
            CupertinoIcons.chevron_right,
            'Next',
            canGoForward ? onForward : null,
          ),
        ],
      ),
    );
  }
}

/// "₹1,200 less than last month" with an arrow; calm wording, colour only
/// hints (mint for less, orange for more).
class _Comparison extends StatelessWidget {
  const _Comparison({
    required this.current,
    required this.previous,
    required this.label,
  });

  final int current;
  final int previous;
  final String label;

  @override
  Widget build(BuildContext context) {
    if (previous == 0) {
      return Text(
        'Nothing to compare with $label.',
        style: SavvoText.caption.resolve(context),
      );
    }
    final diff = current - previous;
    final less = diff <= 0;
    final color = CupertinoDynamicColor.resolve(
      less ? SavvoColors.deepMint : SavvoColors.nearBudget,
      context,
    );
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: Row(
        key: ValueKey('$current-$previous'),
        children: [
          Icon(
            less
                ? CupertinoIcons.arrow_down_right
                : CupertinoIcons.arrow_up_right,
            size: 14,
            color: color,
          ),
          const SizedBox(width: SavvoSpacing.xxs),
          Text(
            '${formatRupees(diff.abs())} ${less ? 'less' : 'more'} than $label',
            style: SavvoText.caption.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// One bar per category, scaled to the largest. Bars grow in; tapping a row
/// expands it to list that category's payments in the period.
class _CategoryBars extends StatelessWidget {
  const _CategoryBars({
    super.key,
    required this.totals,
    required this.total,
    required this.expanded,
    required this.from,
    required this.to,
    required this.onToggle,
  });

  final List<CategoryTotal> totals;
  final int total;
  final Category? expanded;
  final DateTime from;
  final DateTime to;
  final ValueChanged<Category> onToggle;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final max = totals.first.amountPaise;
    final track = CupertinoDynamicColor.resolve(SavvoColors.track, context);
    final brightness = CupertinoTheme.brightnessOf(context);

    return Column(
      children: [
        for (final (i, t) in totals.indexed) ...[
          const Rule(),
          Pressable(
            pressedScale: 0.98,
            onTap: () => onToggle(t.category),
            child: Semantics(
              button: true,
              label:
                  '${t.category.label}: ${formatRupees(t.amountPaise)}, '
                  '${(t.amountPaise * 100 / total).round()} percent',
              excludeSemantics: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: SavvoSpacing.sm),
                child: Row(
                  children: [
                    CategoryGlyph(category: t.category),
                    const SizedBox(width: SavvoSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  t.category.label,
                                  style: SavvoText.body.resolve(context),
                                ),
                              ),
                              Text(
                                formatRupees(t.amountPaise),
                                style: SavvoText.bodyStrong.resolve(context),
                              ),
                              AnimatedRotation(
                                turns: expanded == t.category ? 0.25 : 0,
                                duration: const Duration(milliseconds: 220),
                                child: Icon(
                                  CupertinoIcons.chevron_right,
                                  size: 14,
                                  color: CupertinoDynamicColor.resolve(
                                    SavvoColors.inkSecondary,
                                    context,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: SavvoSpacing.xxs),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(
                              SavvoRadius.pill,
                            ),
                            child: Stack(
                              children: [
                                Container(height: 6, color: track),
                                TweenAnimationBuilder<double>(
                                  tween: Tween(
                                    begin: 0,
                                    end: t.amountPaise / max,
                                  ),
                                  duration: Duration(
                                    milliseconds: 600 + i * 80,
                                  ),
                                  curve: Curves.easeOutCubic,
                                  builder: (context, f, _) =>
                                      FractionallySizedBox(
                                        widthFactor: f,
                                        child: Container(
                                          height: 6,
                                          color: SavvoColors.strong(
                                            t.category.tileColor,
                                            brightness,
                                          ),
                                        ),
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            child: expanded != t.category
                ? const SizedBox(width: double.infinity)
                : Column(
                    children: [
                      for (final tx in store.transactions.where(
                        (x) =>
                            x.isDebit &&
                            x.category == t.category &&
                            !x.date.isBefore(from) &&
                            x.date.isBefore(to),
                      ))
                        TransactionRow(
                          transaction: tx,
                          onTap: () => openTransactionDetail(context, tx.id),
                        ),
                    ],
                  ),
          ),
        ],
        const Rule(),
      ],
    );
  }
}
