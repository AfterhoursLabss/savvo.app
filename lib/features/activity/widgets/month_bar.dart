import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../../core/format/currency.dart';
import '../../../core/format/date.dart';
import '../../../core/theme/theme.dart';
import '../../../widgets/pressable.dart';

/// Horizontal month chips: "All time" then every month with payments (newest
/// first), each showing what was spent. The selected chip fills Deep Mint.
class MonthBar extends StatelessWidget {
  /// Creates the bar. [selected] null means all months.
  const MonthBar({
    super.key,
    required this.months,
    required this.selected,
    required this.now,
    required this.onChanged,
  });

  /// Months with payments and their spend, newest first.
  final List<(DateTime, int)> months;

  /// Selected month (first day), or null for all.
  final DateTime? selected;

  /// Today, to show "This month" and omit the current year.
  final DateTime now;

  /// Called with the new selection.
  final ValueChanged<DateTime?> onChanged;

  String _label(DateTime m) {
    if (m.year == now.year && m.month == now.month) return 'This month';
    final name = formatMonth(m).substring(0, 3);
    return m.year == now.year ? name : '$name ${m.year % 100}';
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 58,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: SavvoSpacing.md),
        children: [
          _Chip(
            title: 'All time',
            subtitle: formatRupees(months.fold(0, (sum, m) => sum + m.$2)),
            selected: selected == null,
            onTap: () => onChanged(null),
          ),
          for (final (m, spent) in months)
            _Chip(
              title: _label(m),
              subtitle: formatRupees(spent),
              selected: selected == m,
              onTap: () => onChanged(m),
            ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = CupertinoDynamicColor.resolve(SavvoColors.deepMint, context);
    final onAccent = CupertinoDynamicColor.resolve(
      SavvoColors.onAccent,
      context,
    );
    final card = CupertinoDynamicColor.resolve(SavvoColors.card, context);
    return Padding(
      padding: const EdgeInsets.only(right: SavvoSpacing.xs),
      child: Center(
        child: Pressable(
          haptic: false,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Semantics(
            button: true,
            selected: selected,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(
                horizontal: SavvoSpacing.md,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: selected ? accent : card,
                borderRadius: BorderRadius.circular(SavvoRadius.card),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: SavvoText.secondary
                        .copyWith(
                          fontWeight: FontWeight.w600,
                          color: selected ? onAccent : SavvoColors.ink,
                        )
                        .resolve(context),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: SavvoText.caption
                          .copyWith(
                            fontSize: 11,
                            color: selected ? onAccent : null,
                          )
                          .resolve(context),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
