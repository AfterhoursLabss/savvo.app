import 'package:flutter/cupertino.dart';

import '../core/format/currency.dart';
import '../core/format/date.dart';
import '../core/theme/theme.dart';
import '../data/models/transaction.dart';
import 'category_glyph.dart';
import 'flow_arrow.dart';

/// Hero tag shared by a transaction's category tile in rows and on its
/// detail screen, so the tile flies between them.
String categoryHeroTag(String transactionId) => 'category-$transactionId';

/// One transaction as a list row: category icon, payee, "Category · time",
/// and the amount on the right.
///
/// Money out is the plain amount, since most rows are; money in stands out
/// with a green ↙ and "+₹500" in Deep Mint. Payments
/// left out of totals show "Not counted" and a struck-through grey amount.
/// Rows the app wants reviewed show a small orange dot next to the payee.
class TransactionRow extends StatelessWidget {
  /// Creates a row for [transaction]. [onTap] opens its detail screen.
  const TransactionRow({super.key, required this.transaction, this.onTap});

  /// Transaction to show.
  final Transaction transaction;

  /// Called when the row is tapped.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = transaction;
    final amount = formatRupees(t.amountPaise);
    return CupertinoListTile(
      onTap: onTap,
      leading: Hero(
        tag: categoryHeroTag(t.id),
        child: CategoryGlyph(category: t.category),
      ),
      leadingSize: 24,
      leadingToTitle: SavvoSpacing.sm,
      padding: const EdgeInsets.fromLTRB(
        SavvoSpacing.lg,
        SavvoSpacing.sm,
        14,
        SavvoSpacing.sm,
      ),
      title: Row(
        children: [
          Flexible(child: Text(t.payee, overflow: TextOverflow.ellipsis)),
          if (t.needsReview) ...[
            const SizedBox(width: SavvoSpacing.xs),
            Semantics(
              label: 'Needs review',
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: SavvoColors.nearBudget,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ],
      ),
      subtitle: Text(
        t.excluded
            ? 'Not counted · ${formatTime(t.date)}'
            : '${t.category.label} · ${formatTime(t.date)}',
      ),
      additionalInfo: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!t.isDebit) ...[
            FlowArrow(direction: t.direction),
            const SizedBox(width: SavvoSpacing.xxs),
          ],
          Text(
            t.isDebit ? amount : '+$amount',
            style: SavvoText.bodyStrong
                .copyWith(
                  color: t.excluded
                      ? SavvoColors.inkSecondary
                      : t.isDebit
                      ? SavvoColors.ink
                      : SavvoColors.deepMint,
                  decoration: t.excluded ? TextDecoration.lineThrough : null,
                )
                .resolve(context),
          ),
        ],
      ),
    );
  }
}
