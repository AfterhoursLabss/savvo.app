import 'package:flutter/cupertino.dart';

import '../../core/format/date.dart';
import '../../core/theme/theme.dart';
import '../../data/app_scope.dart';
import '../../data/settings_store.dart';
import '../../widgets/amount_dialog.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/savvo_mark.dart';
import '../../widgets/pressable.dart';
import '../../widgets/sliver_bottom_inset.dart';
import '../../widgets/transaction_row.dart';
import '../activity/transaction_detail_screen.dart';
import '../app_usage/app_sessions.dart';
import '../app_usage/usage_watch.dart';
import '../review/review_sheet.dart';
import '../unlocks/unlock_flow.dart';
import '../unlocks/unlocks.dart';
import '../tour/progress_sheet.dart';
import '../tour/quests_card.dart';
import '../tour/tour_keys.dart';
import 'balance_gaps.dart';
import 'nudges.dart';
import 'widgets/home_backdrop.dart';
import 'widgets/income_card.dart';
import 'widgets/missing_amount_cards.dart';
import 'widgets/nudge_cards.dart';
import 'widgets/payment_check_cards.dart';
import 'widgets/month_summary_card.dart';
import 'widgets/week_chart.dart';

/// Home tab, top to bottom: a greeting with the XP chip and logo
/// over a soft illustrated backdrop ([HomeBackdrop], parallax); this month's
/// total, budget ring and money in / out; what's left of the income; a
/// "needs review" chip; "Missing amount" cards (bank balance dropped more
/// than the logged payments, see [findBalanceGaps]); a "Did you pay with …?"
/// card (a payment app was open with nothing logged, see
/// [findUnloggedSessions]); getting-started quests; the 7-day chart you can
/// scrub; "Savvo noticed" tiles (see `NudgeEngine`); the 5 latest payments.
///
/// Quick add lives in the centre of the tab bar, reachable from every tab.
class HomeScreen extends StatefulWidget {
  /// Creates the Home tab.
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final settings = SettingsScope.of(context);
    final budgetOpen = isUnlocked(context, Unlock.budget);
    final latest = store.latest();
    final reviewCount = store.needsReviewCount;
    // The user's money month: calendar month, or from their salary day.
    final cycle = settings.cycle;
    final from = cycle.startOf(store.now);
    final to = cycle.endOf(store.now);
    final spent = store.spentBetween(from, to);

    return CupertinoPageScaffold(
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: HomeBackdrop(scroll: _scroll),
          ),
          CustomScrollView(
            controller: _scroll,
            slivers: [
              SliverSafeArea(
                bottom: false,
                sliver: SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      SavvoSpacing.lg,
                      SavvoSpacing.md,
                      SavvoSpacing.lg,
                      SavvoSpacing.lg,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                formatLongDate(store.now).toUpperCase(),
                                style: SavvoText.caption
                                    .copyWith(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1,
                                    )
                                    .resolve(context),
                              ),
                              Text(
                                greetingFor(store.now),
                                style: SavvoText.title
                                    .copyWith(fontSize: 26)
                                    .resolve(context),
                              ),
                            ],
                          ),
                        ),
                        if (settings.tourDone) ...[
                          const XpChip(),
                          const SizedBox(width: SavvoSpacing.xs),
                        ],
                        const SavvoLogo(size: 40),
                      ],
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  SavvoSpacing.lg,
                  SavvoSpacing.xs,
                  SavvoSpacing.lg,
                  0,
                ),
                sliver: SliverList.list(
                  children: [
                    FadeSlideIn(
                      child: MonthSummaryCard(
                        key: TourKeys.summary,
                        title: cycle.isCalendar
                            ? 'Spent in ${formatMonth(from)}'
                            : 'Spent since ${from.day} ${formatMonth(from).substring(0, 3)}',
                        spentPaise: spent,
                        receivedPaise: store.receivedBetween(from, to),
                        budgetPaise: budgetOpen
                            ? settings.monthlyBudgetPaise
                            : null,
                        lockedBudgetNote:
                            'Budget opens at ${unlockInfo(Unlock.budget).xp} XP',
                        onLockedBudget: () =>
                            showLockedSheet(context, Unlock.budget),
                      ),
                    ),
                    const SizedBox(height: SavvoSpacing.sm),
                    FadeSlideIn(
                      index: 1,
                      child: IncomeCard(
                        key: TourKeys.income,
                        incomePaise: settings.monthlyIncomePaise,
                        spentPaise: spent,
                        onEdit: () => editMonthlyIncome(
                          context,
                          currentPaise: settings.monthlyIncomePaise,
                          save: SettingsScope.read(context).setMonthlyIncome,
                        ),
                      ),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topLeft,
                      child: reviewCount == 0
                          ? const SizedBox(width: double.infinity)
                          : Padding(
                              padding: const EdgeInsets.only(
                                top: SavvoSpacing.sm,
                              ),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: _ReviewChip(
                                  count: reviewCount,
                                  onTap: () => showReviewSheet(context),
                                ),
                              ),
                            ),
                    ),
                    MissingAmountCards(
                      gaps: findBalanceGaps(
                        store.transactions,
                        now: store.now,
                        dismissed: settings.dismissedGaps,
                        // Not watching yet (SMS off): nothing to ask about.
                        watchingSince: settings.balanceWatchSince ?? store.now,
                      ),
                    ),
                    PaymentCheckCards(
                      visits: findUnloggedSessions(
                        UsageScope.of(context).sessions,
                        store.transactions,
                        now: store.now,
                        dismissed: settings.dismissedVisits,
                      ),
                    ),
                    const UnlockReadyCard(),
                    const QuestsSlot(),
                    const SizedBox(height: SavvoSpacing.sm),
                    FadeSlideIn(
                      index: 2,
                      child: WeekChart(
                        days: store.dailySpend(),
                        now: store.now,
                      ),
                    ),
                    const SizedBox(height: SavvoSpacing.lg),
                    FadeSlideIn(
                      index: 3,
                      child: NudgeCards(
                        key: TourKeys.nudges,
                        nudges: NudgeEngine.build(
                          transactions: store.transactions,
                          now: store.now,
                          budgetPaise: budgetOpen
                              ? settings.monthlyBudgetPaise
                              : 0,
                          incomePaise: settings.monthlyIncomePaise,
                          cycle: cycle,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SliverToBoxAdapter(
                child: latest.isEmpty
                    ? const _EmptyLatest()
                    : CupertinoListSection.insetGrouped(
                        header: const Text('Latest'),
                        children: [
                          for (final (i, t) in latest.indexed)
                            FadeSlideIn(
                              key: ValueKey(t.id),
                              index: 4 + i,
                              child: TransactionRow(
                                transaction: t,
                                onTap: () =>
                                    openTransactionDetail(context, t.id),
                              ),
                            ),
                        ],
                      ),
              ),
              const SliverBottomInset(),
            ],
          ),
        ],
      ),
    );
  }
}

/// Pill showing how many payments need the user's confirmation. Tapping it
/// opens the review flow.
class _ReviewChip extends StatelessWidget {
  const _ReviewChip({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Semantics(
        button: true,
        child: Container(
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsets.symmetric(horizontal: SavvoSpacing.sm),
          decoration: BoxDecoration(
            color: SavvoColors.butter,
            borderRadius: BorderRadius.circular(SavvoRadius.pill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                CupertinoIcons.sparkles,
                size: 16,
                color: SavvoColors.onTile,
              ),
              const SizedBox(width: SavvoSpacing.xxs),
              Text(
                count == 1 ? '1 needs review' : '$count need review',
                style: SavvoText.caption.copyWith(
                  color: SavvoColors.onTile,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: SavvoSpacing.xxs),
              const Icon(
                CupertinoIcons.chevron_right,
                size: 12,
                color: SavvoColors.onTile,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown on first launch before any payment is logged.
class _EmptyLatest extends StatelessWidget {
  const _EmptyLatest();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(SavvoSpacing.xxl),
      child: Text(
        'No payments yet. Tap + to add one, or they will show up here as '
        'soon as one is logged.',
        textAlign: TextAlign.center,
        style: SavvoText.secondary.resolve(context),
      ),
    );
  }
}
