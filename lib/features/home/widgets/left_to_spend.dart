import 'package:flutter/cupertino.dart';

import '../../../core/theme/theme.dart';
import '../../../widgets/animated_rupees.dart';
import '../../../widgets/pressable.dart';
import '../../../widgets/ruled_section.dart';
import '../../tour/tour_keys.dart';

/// Colour for how much of a budget or income is used: Deep Mint when on
/// track, orange from 80%, red once over 100%.
Color usedColor(double used) {
  if (used > 1) return SavvoColors.overBudget;
  if (used >= 0.8) return SavvoColors.nearBudget;
  return SavvoColors.deepMint;
}

/// What's left of the monthly budget and of the income, side by side with a
/// thin rule between. The rule under each fills up as it gets used.
///
/// The budget side shows a lock while it is an unlock still to be earned;
/// the income side asks for an income until there is one. Tapping either
/// changes it.
class LeftToSpend extends StatelessWidget {
  /// Creates the pair.
  const LeftToSpend({
    super.key,
    required this.spentPaise,
    required this.budgetPaise,
    required this.incomePaise,
    required this.lockedBudgetNote,
    required this.onBudget,
    required this.onIncome,
  });

  /// Spent this month, in paise.
  final int spentPaise;

  /// Monthly budget in paise; null while it is locked.
  final int? budgetPaise;

  /// Monthly income in paise; 0 when not set.
  final int incomePaise;

  /// Shown instead of the budget while it is locked ("Budget opens at 60 XP").
  final String lockedBudgetNote;

  /// Tapping the budget, or its lock.
  final VoidCallback onBudget;

  /// Tapping the income.
  final VoidCallback onIncome;

  @override
  Widget build(BuildContext context) {
    final budget = budgetPaise;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: budget == null
                ? _Offer(
                    icon: CupertinoIcons.lock_fill,
                    text: lockedBudgetNote,
                    semantics:
                        'Monthly budget is locked. Show how to unlock it',
                    onTap: onBudget,
                  )
                : _Left(
                    label: 'Left in your budget',
                    overLabel: 'Over your budget',
                    semantics: 'Change budget',
                    totalPaise: budget,
                    spentPaise: spentPaise,
                    onTap: onBudget,
                  ),
          ),
          Container(
            width: 1,
            margin: const EdgeInsets.only(right: SavvoSpacing.lg),
            color: CupertinoDynamicColor.resolve(SavvoColors.rule, context),
          ),
          Expanded(
            child: KeyedSubtree(
              key: TourKeys.income,
              child: incomePaise <= 0
                  ? _Offer(
                      icon: CupertinoIcons.add,
                      text: 'Add your income to see what’s left',
                      semantics: 'Add your monthly income',
                      onTap: onIncome,
                    )
                  : _Left(
                      label: 'Left from your income',
                      overLabel: 'Over your income',
                      semantics: 'Edit income',
                      totalPaise: incomePaise,
                      spentPaise: spentPaise,
                      onTap: onIncome,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Left extends StatelessWidget {
  const _Left({
    required this.label,
    required this.overLabel,
    required this.semantics,
    required this.totalPaise,
    required this.spentPaise,
    required this.onTap,
  });

  final String label;
  final String overLabel;
  final String semantics;
  final int totalPaise;
  final int spentPaise;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final left = totalPaise - spentPaise;
    final over = left < 0;
    final used = totalPaise == 0 ? 1.0 : spentPaise / totalPaise;
    return Pressable(
      onTap: onTap,
      child: Semantics(
        button: true,
        hint: semantics,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: SavvoSpacing.lg),
            Text(
              over ? overLabel : label,
              style: SavvoText.caption.resolve(context),
            ),
            RupeeFigure(
              paise: left.abs(),
              style: SavvoText.largeTitle.copyWith(
                color: over ? SavvoColors.overBudget : null,
              ),
            ),
            const Spacer(),
            const SizedBox(height: SavvoSpacing.md),
            _UsedRule(used: used),
          ],
        ),
      ),
    );
  }
}

/// The rule under a figure, filled as far as the money is used.
class _UsedRule extends StatelessWidget {
  const _UsedRule({required this.used});

  final double used;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 3,
    child: Stack(
      alignment: Alignment.bottomLeft,
      children: [
        const Rule(),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: used.clamp(0, 1)),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => FractionallySizedBox(
            widthFactor: v,
            heightFactor: 1,
            child: ColoredBox(
              color: CupertinoDynamicColor.resolve(usedColor(used), context),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Stands in for a figure there isn't one for yet: an icon and what to do.
class _Offer extends StatelessWidget {
  const _Offer({
    required this.icon,
    required this.text,
    required this.semantics,
    required this.onTap,
  });

  final IconData icon;
  final String text;
  final String semantics;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = CupertinoDynamicColor.resolve(SavvoColors.deepMint, context);
    return Pressable(
      onTap: onTap,
      child: Semantics(
        button: true,
        label: semantics,
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: SavvoSpacing.lg),
            Icon(icon, size: 20, color: accent),
            const SizedBox(height: SavvoSpacing.xs),
            Padding(
              padding: const EdgeInsets.only(right: SavvoSpacing.sm),
              child: Text(
                text,
                style: SavvoText.secondary
                    .copyWith(color: SavvoColors.ink)
                    .resolve(context),
              ),
            ),
            const Spacer(),
            const SizedBox(height: SavvoSpacing.md),
            const Rule(),
          ],
        ),
      ),
    );
  }
}
