import 'package:flutter/cupertino.dart';

import '../../../core/format/currency.dart';
import '../../../core/theme/theme.dart';
import '../../../data/models/transaction.dart';
import '../../../widgets/animated_rupees.dart';
import '../../../widgets/flow_arrow.dart';
import 'budget_ring.dart';

/// The hero card on Home: this month's spend in large type, the budget ring,
/// one calm line about the budget, and a money in / money out row.
class MonthSummaryCard extends StatelessWidget {
  /// Creates the card.
  const MonthSummaryCard({
    super.key,
    required this.title,
    required this.spentPaise,
    required this.receivedPaise,
    required this.budgetPaise,
  });

  /// Heading above the amount: "Spent in November" or, with a salary-day
  /// cycle, "Spent since 25 Nov".
  final String title;

  /// Amount spent this month, in paise.
  final int spentPaise;

  /// Amount received this month (salary, refunds, transfers in), in paise.
  final int receivedPaise;

  /// Monthly budget, in paise.
  final int budgetPaise;

  @override
  Widget build(BuildContext context) {
    final used = budgetPaise == 0 ? 0.0 : spentPaise / budgetPaise;
    final left = budgetPaise - spentPaise;
    final status = left >= 0
        ? '${formatRupees(left)} left of ${formatRupees(budgetPaise)}'
        : "You're ${formatRupees(-left)} over budget";

    return Container(
      padding: const EdgeInsets.all(SavvoSpacing.md),
      decoration: BoxDecoration(
        color: CupertinoDynamicColor.resolve(SavvoColors.glassCard, context),
        borderRadius: BorderRadius.circular(SavvoRadius.card),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: SavvoText.secondary.resolve(context)),
                    const SizedBox(height: SavvoSpacing.xxs),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: AnimatedRupees(
                        paise: spentPaise,
                        style: SavvoText.amountHero.resolve(context),
                      ),
                    ),
                    const SizedBox(height: SavvoSpacing.xxs),
                    Text(
                      status,
                      style: SavvoText.caption
                          .copyWith(
                            color: left >= 0 ? null : SavvoColors.overBudget,
                          )
                          .resolve(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: SavvoSpacing.md),
              BudgetRing(used: used),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: SavvoSpacing.sm),
            child: Container(
              height: 0.5,
              color: CupertinoDynamicColor.resolve(SavvoColors.track, context),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: FlowStat(
                  label: 'Money in',
                  paise: receivedPaise,
                  incoming: true,
                ),
              ),
              const SizedBox(width: SavvoSpacing.sm),
              Expanded(
                child: FlowStat(
                  label: 'Money out',
                  paise: spentPaise,
                  incoming: false,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One side of the money in / money out row: a green ↙ or red ↗ badge, a
/// label and the amount ("+" for money in, "−" for money out).
class FlowStat extends StatelessWidget {
  /// Creates the stat.
  const FlowStat({
    super.key,
    required this.label,
    required this.paise,
    required this.incoming,
  });

  /// "Money in" or "Money out".
  final String label;

  /// Amount in paise (positive).
  final int paise;

  /// True for money received.
  final bool incoming;

  @override
  Widget build(BuildContext context) {
    final accent = incoming
        ? CupertinoDynamicColor.resolve(SavvoColors.deepMint, context)
        : CupertinoDynamicColor.resolve(SavvoColors.ink, context);
    return Semantics(
      label: '$label ${formatRupees(paise)}',
      excludeSemantics: true,
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: CupertinoDynamicColor.resolve(
                incoming ? SavvoColors.moneyIn : SavvoColors.moneyOut,
                context,
              ).withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: FlowArrow(
              direction: incoming ? Direction.credit : Direction.debit,
              size: 16,
            ),
          ),
          const SizedBox(width: SavvoSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: SavvoText.caption.resolve(context)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AnimatedRupees(
                    paise: paise,
                    prefix: paise == 0 ? '' : (incoming ? '+' : '−'),
                    style: SavvoText.bodyStrong
                        .copyWith(color: accent)
                        .resolve(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
