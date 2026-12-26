import 'package:flutter/cupertino.dart';

import '../../core/format/currency.dart';
import '../../core/format/date.dart';
import '../../core/theme/theme.dart';
import '../../data/app_scope.dart';
import '../../data/models/transaction.dart';
import '../../data/settings_store.dart';
import '../../shell/shell_tabs.dart';
import '../../widgets/amount_dialog.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/ruled_section.dart';
import '../../widgets/sliver_bottom_inset.dart';
import '../../widgets/transaction_row.dart';
import '../activity/transaction_detail_screen.dart';
import '../app_usage/app_sessions.dart';
import '../app_usage/usage_watch.dart';
import '../review/review_sheet.dart';
import '../settings/money_editors.dart';
import '../tour/quests_card.dart';
import '../tour/tour_keys.dart';
import '../unlocks/unlock_flow.dart';
import '../unlocks/unlocks.dart';
import 'balance_gaps.dart';
import 'nudges.dart';
import 'widgets/home_block.dart';
import 'widgets/left_to_spend.dart';
import 'widgets/missing_amount_cards.dart';
import 'widgets/month_skyline.dart';
import 'widgets/noticed.dart';
import 'widgets/payment_check_cards.dart';

/// Home tab, top to bottom: the month's total over its skyline, one building
/// per day ([MonthSkyline]); what's left of the budget and the income; a line
/// for payments that need a category and one for money in; "A ₹40 payment we
/// missed?" (bank balance dropped more than the logged payments, see
/// [findBalanceGaps]); "Did you pay with …?" (a payment app was open with
/// nothing logged, see [findUnloggedSessions]); an unlock that's ready;
/// getting-started quests; what Savvo noticed (see [NudgeEngine]); the 5
/// latest payments by day.
///
/// No cards: rules and space separate things, and each number appears once.
/// Quick add lives in the centre of the tab bar, reachable from every tab.
class HomeScreen extends StatefulWidget {
  /// Creates the Home tab.
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scroll = ScrollController();
  final _hero = GlobalKey();

  /// How far the page is pulled down past its top, and whether the skyline
  /// has scrolled out from under the status bar.
  final _edge = ValueNotifier<(double pulled, bool past)>((0, false));

  /// The skyline's height, measured after each build: scrolling can notify
  /// in the middle of a layout, when nothing may be measured.
  double _heroHeight = double.infinity;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  void _onScroll() {
    final offset = _scroll.offset;
    final status = MediaQuery.paddingOf(context).top;
    _edge.value = (offset < 0 ? -offset : 0, offset >= _heroHeight - status);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _edge.dispose();
    super.dispose();
  }

  /// Keeps the sky behind the status bar until the skyline has scrolled
  /// past, and fills the gap when the page is pulled down.
  Widget _skyEdge(BuildContext context) {
    final sky = CupertinoDynamicColor.resolve(SavvoColors.sky, context);
    final page = CupertinoDynamicColor.resolve(SavvoColors.background, context);
    final status = MediaQuery.paddingOf(context).top;
    return ValueListenableBuilder(
      valueListenable: _edge,
      builder: (context, edge, _) {
        final (pulled, past) = edge;
        return Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            height: status + pulled,
            width: double.infinity,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              color: past ? page : sky,
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _heroHeight = _hero.currentContext?.size?.height ?? double.infinity;
      }
    });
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
    final received = store.receivedBetween(from, to);
    final nudges = NudgeEngine.build(
      transactions: store.transactions,
      now: store.now,
      budgetPaise: budgetOpen ? settings.monthlyBudgetPaise : 0,
      incomePaise: settings.monthlyIncomePaise,
      cycle: cycle,
    );

    return CupertinoPageScaffold(
      child: Stack(
        children: [
          CustomScrollView(
            controller: _scroll,
            slivers: [
              SliverToBoxAdapter(
                child: MonthSkyline(
                  key: _hero,
                  title: cycle.label(store.now),
                  spentPaise: spent,
                  days: store.spendByDay(from, to),
                  now: store.now,
                  showXp: settings.tourDone,
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SavvoSpacing.lg,
                ),
                sliver: SliverList.list(
                  children: [
                    LeftToSpend(
                      spentPaise: spent,
                      budgetPaise: budgetOpen
                          ? settings.monthlyBudgetPaise
                          : null,
                      incomePaise: settings.monthlyIncomePaise,
                      lockedBudgetNote:
                          readyUnlocks(
                            context,
                          ).any((u) => u.unlock == Unlock.budget)
                          ? 'Your budget is ready to unlock'
                          : 'Budget opens at ${unlockInfo(Unlock.budget).xp} XP',
                      onBudget: () => budgetOpen
                          ? editMonthlyBudget(context)
                          : showLockedSheet(context, Unlock.budget),
                      onIncome: () => editMonthlyIncome(
                        context,
                        currentPaise: settings.monthlyIncomePaise,
                        save: SettingsScope.read(context).setMonthlyIncome,
                      ),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topLeft,
                      child: reviewCount == 0
                          ? const SizedBox(width: double.infinity)
                          : HomeLine(
                              label: reviewCount == 1
                                  ? '1 payment needs a category'
                                  : '$reviewCount payments need a category',
                              onTap: () => showReviewSheet(context),
                            ),
                    ),
                    if (received > 0)
                      HomeLine(
                        label: 'Money in',
                        value: '+${formatRupees(received)}',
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
                    if (nudges.isNotEmpty) ...[
                      const Rule(),
                      const SizedBox(height: SavvoSpacing.sm),
                      Noticed(key: TourKeys.nudges, nudges: nudges),
                      const SizedBox(height: SavvoSpacing.sm),
                    ],
                  ],
                ),
              ),
              SliverToBoxAdapter(
                child: latest.isEmpty
                    ? const _EmptyLatest()
                    : _Latest(
                        transactions: latest,
                        now: store.now,
                        spentOn: (day) => store.spentBetween(
                          day,
                          DateTime(day.year, day.month, day.day + 1),
                        ),
                      ),
              ),
              const SliverBottomInset(),
            ],
          ),
          Positioned.fill(child: IgnorePointer(child: _skyEdge(context))),
        ],
      ),
    );
  }
}

/// The latest payments under a heading per day, and a way to the rest.
class _Latest extends StatelessWidget {
  const _Latest({
    required this.transactions,
    required this.now,
    required this.spentOn,
  });

  final List<Transaction> transactions;
  final DateTime now;

  /// Everything spent on a day, in paise: the list may stop halfway one.
  final int Function(DateTime day) spentOn;

  static DateTime _dayOf(DateTime t) => DateTime(t.year, t.month, t.day);

  @override
  Widget build(BuildContext context) {
    final days = <String, List<Transaction>>{};
    for (final t in transactions) {
      (days[formatDayLabel(t.date, now)] ??= []).add(t);
    }
    var i = 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final MapEntry(key: label, value: rows) in days.entries)
          RuledSection(
            header: _DayHeading(
              label: label,
              spentPaise: spentOn(_dayOf(rows.first.date)),
            ),
            children: [
              for (final t in rows)
                FadeSlideIn(
                  key: ValueKey(t.id),
                  index: 4 + i++,
                  child: TransactionRow(
                    transaction: t,
                    onTap: () => openTransactionDetail(context, t.id),
                  ),
                ),
            ],
          ),
        CupertinoButton(
          padding: const EdgeInsets.symmetric(horizontal: SavvoSpacing.lg),
          minimumSize: const Size.square(SavvoSpacing.minTapTarget + 8),
          onPressed: () => ShellTabs.show(ShellTabs.activity),
          child: Text(
            'All payments',
            style: SavvoText.bodyStrong
                .copyWith(color: SavvoColors.deepMint)
                .resolve(context),
          ),
        ),
      ],
    );
  }
}

/// A day and what was spent on it.
class _DayHeading extends StatelessWidget {
  const _DayHeading({required this.label, required this.spentPaise});

  final String label;
  final int spentPaise;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(label)),
      if (spentPaise > 0) Text(formatRupees(spentPaise)),
    ],
  );
}

/// Shown on first launch before any payment is logged.
class _EmptyLatest extends StatelessWidget {
  const _EmptyLatest();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: SavvoSpacing.lg,
        vertical: SavvoSpacing.xl,
      ),
      child: Text(
        'No payments yet. Tap + to add one, or they will show up here as '
        'soon as one is logged.',
        style: SavvoText.secondary.resolve(context),
      ),
    );
  }
}
