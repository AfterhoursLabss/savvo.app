import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/format/date.dart';
import '../../core/theme/theme.dart';
import '../../data/app_scope.dart';
import '../../data/month_cycle.dart';
import '../../data/settings_store.dart';
import '../../widgets/pressable.dart';
import '../insights/report_period.dart';
import '../share/share_card.dart';
import 'recap.dart';
import 'recap_card.dart';
import 'recap_line.dart';

/// Every recap there is, by week, month and year, newest first. Tap one to
/// look at it and share it. Opened from Insights.
class RecapsScreen extends StatefulWidget {
  /// Creates the screen.
  const RecapsScreen({super.key});

  @override
  State<RecapsScreen> createState() => _RecapsScreenState();
}

class _RecapsScreenState extends State<RecapsScreen> {
  ReportPeriod _period = ReportPeriod.week;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final cycle = SettingsScope.of(context).cycle;
    final recaps = RecapShelf.all(
      store.transactions,
      period: _period,
      now: store.now,
      cycle: cycle,
    );
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(middle: Text('Recaps')),
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                SavvoSpacing.lg,
                SavvoSpacing.md,
                SavvoSpacing.lg,
                SavvoSpacing.lg,
              ),
              sliver: SliverList.list(
                children: [
                  CupertinoSlidingSegmentedControl<ReportPeriod>(
                    backgroundColor: SavvoColors.card,
                    thumbColor: SavvoColors.thumb,
                    groupValue: _period,
                    onValueChanged: (p) {
                      if (p == null) return;
                      HapticFeedback.selectionClick();
                      setState(() => _period = p);
                    },
                    children: {
                      for (final p in ReportPeriod.values)
                        p: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: SavvoSpacing.xs - 2,
                          ),
                          child: Text('${p.label}s'),
                        ),
                    },
                  ),
                  const SizedBox(height: SavvoSpacing.md),
                  Text(
                    _next(store.now, cycle, none: recaps.isEmpty),
                    style: SavvoText.secondary.resolve(context),
                  ),
                ],
              ),
            ),
            SliverLayoutBuilder(
              builder: (context, box) {
                const gap = SavvoSpacing.md;
                final room = box.crossAxisExtent - SavvoSpacing.lg * 2;
                final columns = (room / 220).ceil().clamp(2, 5);
                final width = (room - gap * (columns - 1)) / columns;
                final words = MediaQuery.textScalerOf(context).scale(50);
                return SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    SavvoSpacing.lg,
                    0,
                    SavvoSpacing.lg,
                    MediaQuery.paddingOf(context).bottom + SavvoSpacing.lg,
                  ),
                  sliver: SliverGrid.builder(
                    key: ValueKey(_period),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: gap,
                      mainAxisSpacing: gap,
                      mainAxisExtent:
                          width / ShareCard.size.aspectRatio + words,
                    ),
                    itemCount: recaps.length,
                    itemBuilder: (context, i) => _Thumbnail(recaps[i]),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  /// When the next one comes out.
  String _next(DateTime now, MonthCycle cycle, {required bool none}) {
    final needs = none ? ' It needs a few payments to go on.' : '';
    switch (_period) {
      case ReportPeriod.week:
        return 'This week’s comes out on Monday.$needs';
      case ReportPeriod.month:
        final day = cycle.endOf(now);
        return 'This ${cycle.noun}’s comes out on ${formatShortDate(day)}.'
            '$needs';
      case ReportPeriod.year:
        final open =
            now.month == DateTime.december && now.day >= RecapShelf.yearFrom;
        return open && !none
            ? 'This year’s keeps growing until 31 Dec.'
            : 'This year’s comes out on ${RecapShelf.yearFrom} Dec.$needs';
    }
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail(this.recap);

  final Recap recap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '${recap.title} recap, ${recap.dates}',
    excludeSemantics: true,
    onTap: () => openRecap(context, recap),
    child: Pressable(
      onTap: () => openRecap(context, recap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShareCardView(RecapCard(recap)),
          const SizedBox(height: SavvoSpacing.xxs + 2),
          Text(
            recap.title,
            maxLines: 1,
            style: SavvoText.bodyStrong.resolve(context),
          ),
          Text(
            recap.period == ReportPeriod.year
                ? recap.isOver
                      ? 'The whole year'
                      : 'So far'
                : recap.lastDay.year == recap.now.year
                ? formatDateRange(recap.from, recap.lastDay)
                : '${formatDateRange(recap.from, recap.lastDay)} '
                      '${recap.lastDay.year}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: SavvoText.caption.resolve(context),
          ),
        ],
      ),
    ),
  );
}
