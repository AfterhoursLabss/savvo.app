import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/format/currency.dart';
import '../../core/format/date.dart';
import '../../core/theme/theme.dart';
import '../../data/app_scope.dart';
import '../../data/category_store.dart';
import '../../data/models/category.dart';
import '../../data/models/transaction.dart';
import '../../data/settings_store.dart';
import '../../widgets/category_picker.dart';
import '../categories/apply_category.dart';
import '../sms/sms_importer.dart' show deletedSmsKey;
import '../../widgets/fade_slide_in.dart';
import '../../widgets/flow_arrow.dart';
import '../../widgets/sliver_bottom_inset.dart';
import '../../widgets/toast.dart';
import '../../widgets/transaction_row.dart';
import 'transaction_detail_screen.dart';
import 'widgets/category_filter_bar.dart';
import 'widgets/month_bar.dart';
import '../../widgets/ruled_section.dart';

/// Activity tab: every payment grouped by day, with search, month chips
/// (any previous month, with its total) and category filter pills.
///
/// Swipe a row right to delete it (with Undo), left to change its category.
/// Long-press a row for a context menu.
class ActivityScreen extends StatefulWidget {
  /// Creates the Activity tab.
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  String _query = '';
  Category? _filter;
  DateTime? _month;
  Direction? _direction;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    CategoryScope.of(context); // rebuild filter pills when categories change
    final groups = store.groupedByDay(
      query: _query,
      category: _filter,
      month: _month,
      direction: _direction,
    );
    final shown = groups.expand((g) => g.transactions);
    final shownSpent = groups.fold(0, (sum, g) => sum + g.spentPaise);
    final shownReceived = groups.fold(0, (sum, g) => sum + g.receivedPaise);
    final filtered =
        _month != null ||
        _filter != null ||
        _query.isNotEmpty ||
        _direction != null;

    return CupertinoPageScaffold(
      child: CustomScrollView(
        slivers: [
          const CupertinoSliverNavigationBar(largeTitle: Text('Activity')),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                SavvoSpacing.md,
                SavvoSpacing.xs,
                SavvoSpacing.md,
                SavvoSpacing.xs,
              ),
              child: CupertinoSearchTextField(
                backgroundColor: SavvoColors.card,
                placeholder: 'Search payee or note',
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: MonthBar(
              months: store.months,
              selected: _month,
              now: store.now,
              onChanged: (m) => setState(() => _month = m),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                SavvoSpacing.md,
                SavvoSpacing.xxs,
                SavvoSpacing.md,
                SavvoSpacing.xxs,
              ),
              child: CupertinoSlidingSegmentedControl<_Flow>(
                backgroundColor: SavvoColors.card,
                thumbColor: SavvoColors.thumb,
                groupValue: switch (_direction) {
                  null => _Flow.all,
                  Direction.debit => _Flow.out,
                  Direction.credit => _Flow.into,
                },
                onValueChanged: (f) {
                  if (f == null) return;
                  HapticFeedback.selectionClick();
                  setState(() => _direction = f.direction);
                },
                children: const {
                  _Flow.all: Text('All'),
                  _Flow.out: _FlowLabel(Direction.debit, 'Money out'),
                  _Flow.into: _FlowLabel(Direction.credit, 'Money in'),
                },
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: CategoryFilterBar(
              selected: _filter,
              onChanged: (c) => setState(() => _filter = c),
            ),
          ),
          if (filtered)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  SavvoSpacing.lg,
                  SavvoSpacing.xs,
                  SavvoSpacing.lg,
                  0,
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Text(
                    [
                      '${shown.length} payment${shown.length == 1 ? '' : 's'}',
                      if (_direction != Direction.credit)
                        '${formatRupees(shownSpent)} out',
                      if (_direction != Direction.debit)
                        '${formatRupees(shownReceived)} in',
                    ].join(' · '),
                    key: ValueKey(
                      '$_month$_filter$_query$_direction${shown.length}',
                    ),
                    style: SavvoText.secondary
                        .copyWith(fontWeight: FontWeight.w600)
                        .resolve(context),
                  ),
                ),
              ),
            ),
          if (groups.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      CupertinoIcons.search,
                      size: 40,
                      color: CupertinoDynamicColor.resolve(
                        SavvoColors.inkSecondary,
                        context,
                      ),
                    ),
                    const SizedBox(height: SavvoSpacing.xs),
                    Text(
                      'No payments found',
                      style: SavvoText.secondary.resolve(context),
                    ),
                  ],
                ),
              ),
            ),
          for (final (i, group) in groups.indexed)
            SliverToBoxAdapter(
              key: ValueKey(
                '${group.day}-$_filter-$_query-$_month-$_direction',
              ),
              child: FadeSlideIn(
                index: i,
                child: RuledSection(
                  header: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(formatDayLabel(group.day, store.now)),
                      _DayTotals(
                        spentPaise: group.spentPaise,
                        receivedPaise: group.receivedPaise,
                      ),
                    ],
                  ),
                  children: [
                    for (final t in group.transactions)
                      _SwipeableRow(key: ValueKey(t.id), transaction: t),
                  ],
                ),
              ),
            ),
          const SliverBottomInset(),
        ],
      ),
    );
  }
}

/// Deletes [t] and shows a toast with Undo. A bank SMS payment is
/// remembered as deleted, so the next SMS scan doesn't bring it back.
void deleteWithUndo(BuildContext context, Transaction t) {
  final store = AppScope.read(context);
  final settings = SettingsScope.read(context);
  final smsKey = deletedSmsKey(t);
  if (smsKey != null) settings.rememberDeletedSms(smsKey);
  HapticFeedback.mediumImpact();
  store.delete(t.id);
  showToast(
    context,
    'Deleted ${formatRupees(t.amountPaise)} · ${t.payee}',
    icon: CupertinoIcons.trash_fill,
    actionLabel: 'Undo',
    onAction: () {
      if (smsKey != null) settings.forgetDeletedSms(smsKey);
      store.restore(t);
    },
  );
}

/// Opens the category picker for [t] and saves the choice.
Future<void> changeCategory(BuildContext context, Transaction t) async {
  final choice = await showCategoryPicker(context, current: t.category);
  final picked = choice?.category;
  if (picked == null || picked == t.category || !context.mounted) return;
  await applyCategory(context, t, picked);
}

/// A [TransactionRow] with swipe actions and a long-press context menu.
class _SwipeableRow extends StatelessWidget {
  const _SwipeableRow({super.key, required this.transaction});

  final Transaction transaction;

  @override
  Widget build(BuildContext context) {
    final row = TransactionRow(
      transaction: transaction,
      onTap: () => openTransactionDetail(context, transaction.id),
    );

    return Dismissible(
      key: ValueKey('dismiss-${transaction.id}'),
      background: const _SwipeBackground(
        color: SavvoColors.overBudget,
        icon: CupertinoIcons.delete,
        label: 'Delete',
        alignment: Alignment.centerLeft,
      ),
      secondaryBackground: const _SwipeBackground(
        color: SavvoColors.deepMint,
        icon: CupertinoIcons.tag,
        label: 'Category',
        alignment: Alignment.centerRight,
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.endToStart) {
          await changeCategory(context, transaction);
          return false;
        }
        return true;
      },
      onDismissed: (_) => deleteWithUndo(context, transaction),
      child: CupertinoContextMenu.builder(
        actions: [
          CupertinoContextMenuAction(
            trailingIcon: CupertinoIcons.doc_text,
            onPressed: () {
              Navigator.pop(context);
              openTransactionDetail(context, transaction.id);
            },
            child: const Text('Open'),
          ),
          CupertinoContextMenuAction(
            trailingIcon: CupertinoIcons.tag,
            onPressed: () {
              Navigator.pop(context);
              changeCategory(context, transaction);
            },
            child: const Text('Change category'),
          ),
          CupertinoContextMenuAction(
            isDestructiveAction: true,
            trailingIcon: CupertinoIcons.delete,
            onPressed: () {
              Navigator.pop(context);
              deleteWithUndo(context, transaction);
            },
            child: const Text('Delete'),
          ),
        ],
        builder: (context, animation) => ColoredBox(
          color: CupertinoDynamicColor.resolve(SavvoColors.background, context),
          child: animation.value > CupertinoContextMenu.animationOpensAt
              ? SizedBox(width: 320, child: row)
              : row,
        ),
      ),
    );
  }
}

class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({
    required this.color,
    required this.icon,
    required this.label,
    required this.alignment,
  });

  final Color color;
  final IconData icon;
  final String label;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: CupertinoDynamicColor.resolve(color, context),
      child: Align(
        alignment: alignment,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: SavvoSpacing.lg),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: CupertinoColors.white),
              const SizedBox(width: SavvoSpacing.xs),
              Text(
                label,
                style: const TextStyle(
                  color: CupertinoColors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Choices in the All / Money out / Money in control.
enum _Flow {
  all(null),
  out(Direction.debit),
  into(Direction.credit);

  const _Flow(this.direction);

  final Direction? direction;
}

/// Arrow + word inside the All / Money out / Money in control.
class _FlowLabel extends StatelessWidget {
  const _FlowLabel(this.direction, this.label);

  final Direction direction;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      FlowArrow(direction: direction),
      const SizedBox(width: SavvoSpacing.xxs),
      Text(label),
    ],
  );
}

/// Right side of a day header: what went out ("₹450") and what came in
/// ("+₹2,000", Deep Mint) that day. Empty sides are left out.
class _DayTotals extends StatelessWidget {
  const _DayTotals({required this.spentPaise, required this.receivedPaise});

  final int spentPaise;
  final int receivedPaise;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (spentPaise > 0) Text(formatRupees(spentPaise)),
        if (spentPaise > 0 && receivedPaise > 0)
          const SizedBox(width: SavvoSpacing.xs),
        if (receivedPaise > 0)
          Text(
            '+${formatRupees(receivedPaise)}',
            style: TextStyle(
              color: CupertinoDynamicColor.resolve(
                SavvoColors.deepMint,
                context,
              ),
            ),
          ),
      ],
    );
  }
}
