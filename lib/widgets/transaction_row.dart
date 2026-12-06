import 'package:flutter/cupertino.dart';

import '../core/format/currency.dart';
import '../core/format/date.dart';
import '../core/theme/theme.dart';
import '../data/models/transaction.dart';
import 'category_tile.dart';
import 'flow_arrow.dart';

/// Hero tag shared by a transaction's category tile in rows and on its
/// detail screen, so the tile flies between them.
String categoryHeroTag(String transactionId) => 'category-$transactionId';

/// One transaction as a list row: category tile, payee, "Category · time",
/// and the amount on the right.
///
/// A red ↗ marks money out and a green ↙ money in, next to the amount
/// (credits also read "+₹500" in Deep Mint). Payments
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
        child: CategoryTile(category: t.category, size: 32),
      ),
      leadingSize: 32,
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
          FlowArrow(direction: t.direction),
          const SizedBox(width: SavvoSpacing.xxs),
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
      trailing: onTap == null ? null : const CupertinoListTileChevron(),
    );
  }
}
