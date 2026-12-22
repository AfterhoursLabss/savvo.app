import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../../core/format/currency.dart';
import '../../../core/format/date.dart';
import '../../../core/theme/theme.dart';
import '../../../data/app_scope.dart';
import '../../../data/models/category.dart';
import '../../../data/settings_store.dart';
import '../../../widgets/toast.dart';
import '../../quick_add/quick_add_sheet.dart';
import '../balance_gaps.dart';
import 'action_pill.dart';

/// "Missing amount" cards on Home: money that left a bank account without
/// Savvo logging it (see [findBalanceGaps]), with three choices: add it as
/// an expense (Quick add, amount filled in, the user picks the category),
/// it was a cash withdrawal, or ignore. Nothing is added without a tap.
///
/// Shows the two newest; hidden when there are none.
class MissingAmountCards extends StatelessWidget {
  /// Creates the cards for [gaps] (newest first).
  const MissingAmountCards({super.key, required this.gaps});

  /// Gaps to ask about.
  final List<BalanceGap> gaps;

  @override
  Widget build(BuildContext context) {
    if (gaps.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        for (final g in gaps.take(2))
          Padding(
            padding: const EdgeInsets.only(top: SavvoSpacing.sm),
            child: _GapCard(key: ValueKey(g.id), gap: g),
          ),
      ],
    );
  }
}

/// "since 9:40 AM", "since yesterday", "since Mon, 16 Nov".
String sinceLabel(DateTime since, DateTime now) {
  final label = formatDayLabel(since, now);
  return switch (label) {
    'Today' => 'since ${formatTime(since)}',
    'Yesterday' => 'since yesterday',
    _ => 'since $label',
  };
}

class _GapCard extends StatelessWidget {
  const _GapCard({super.key, required this.gap});

  final BalanceGap gap;

  void _addAsExpense(BuildContext context) {
    HapticFeedback.lightImpact();
    showQuickAddSheet(
      context,
      prefill: QuickAddPrefill(
        amountPaise: gap.amountPaise,
        date: gap.until,
        hint:
            '${formatRupees(gap.amountPaise)} left ${gap.accountLabel} '
            '${sinceLabel(gap.since, AppScope.read(context).now)}. '
            'What was it?',
        bank: gap.bank,
        account: gap.account,
      ),
    );
  }

  Future<void> _cash(BuildContext context) async {
    final store = AppScope.read(context);
    final t = await store.addManual(
      amountPaise: gap.amountPaise,
      payee: 'Cash withdrawal',
      category: Category.cash,
      date: gap.until,
      bank: gap.bank,
      account: gap.account,
    );
    HapticFeedback.mediumImpact();
    if (!context.mounted) return;
    showToast(
      context,
      'Logged ${formatRupees(t.amountPaise)} as cash',
      actionLabel: 'Undo',
      onAction: () => store.delete(t.id),
    );
  }

  void _ignore(BuildContext context) {
    HapticFeedback.lightImpact();
    final settings = SettingsScope.read(context);
    settings.dismissGap(gap.id);
    showToast(
      context,
      'Ignored ${formatRupees(gap.amountPaise)} on ${gap.accountLabel}',
      actionLabel: 'Undo',
      onAction: () => settings.undismissGap(gap.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = AppScope.of(context).now;
    final accent = CupertinoDynamicColor.resolve(SavvoColors.deepMint, context);
    return Container(
      padding: const EdgeInsets.all(SavvoSpacing.md),
      decoration: BoxDecoration(
        color: CupertinoDynamicColor.resolve(SavvoColors.glassCard, context),
        borderRadius: BorderRadius.circular(SavvoRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: SavvoSize.badge,
                height: SavvoSize.badge,
                decoration: const BoxDecoration(
                  color: SavvoColors.peach,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  CupertinoIcons.search,
                  size: SavvoSize.badgeIcon,
                  color: SavvoColors.onTile,
                ),
              ),
              const SizedBox(width: SavvoSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // A calm question that says where the number comes from,
                    // never "unaccounted": people read that as money gone.
                    Text(
                      'A ${formatRupees(gap.amountPaise)} payment we missed?',
                      style: SavvoText.title.resolve(context),
                    ),
                    const SizedBox(height: SavvoSpacing.xxs),
                    Text(
                      'Your ${gap.accountLabel} balance fell '
                      '${formatRupees(gap.amountPaise)} more than the payments '
                      'Savvo logged ${sinceLabel(gap.since, now)}. Often a small '
                      "UPI payment your bank didn't text about.",
                      style: SavvoText.caption.resolve(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: SavvoSpacing.sm),
          Wrap(
            spacing: SavvoSpacing.xs,
            runSpacing: SavvoSpacing.xs,
            children: [
              ActionPill(
                label: 'Add as expense',
                fill: accent,
                ink: CupertinoDynamicColor.resolve(
                  SavvoColors.onAccent,
                  context,
                ),
                onTap: () => _addAsExpense(context),
              ),
              ActionPill(
                label: 'It was cash',
                fill: CupertinoDynamicColor.resolve(SavvoColors.track, context),
                ink: CupertinoDynamicColor.resolve(SavvoColors.ink, context),
                onTap: () => _cash(context),
              ),
              ActionPill(
                label: 'Ignore',
                fill: SavvoColors.clear,
                ink: CupertinoDynamicColor.resolve(
                  SavvoColors.inkSecondary,
                  context,
                ),
                onTap: () => _ignore(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
