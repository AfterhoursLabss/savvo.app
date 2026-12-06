import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/format/currency.dart';
import '../../core/format/date.dart';
import '../../core/theme/theme.dart';
import '../../data/app_scope.dart';
import '../../data/models/category.dart';
import '../../data/models/transaction.dart';
import '../../widgets/category_tile.dart';
import '../categories/apply_category.dart';
import '../../widgets/savvo_mark.dart';
import '../../widgets/pressable.dart';

/// Opens the review flow for payments the app is unsure about.
Future<void> showReviewSheet(BuildContext context) {
  return showCupertinoModalPopup<void>(
    context: context,
    builder: (_) => const ReviewSheet(),
  );
}

/// Walks through each payment that needs review, one card at a time.
///
/// One tap does it: the app's guess is pre-selected, and tapping any
/// category (the guess included) confirms it. The card
/// slides away and the next one slides in. Ends on an "All caught up"
/// screen.
class ReviewSheet extends StatelessWidget {
  /// Creates the sheet.
  const ReviewSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final queue = store.needsReview;
    final background = CupertinoDynamicColor.resolve(
      SavvoColors.groupedBackground,
      context,
    );

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.86,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(SavvoRadius.sheet),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            SavvoSpacing.lg,
            SavvoSpacing.sm,
            SavvoSpacing.lg,
            SavvoSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Review',
                      style: SavvoText.title.resolve(context),
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Text(
                      queue.isEmpty ? '' : '${queue.length} left',
                      key: ValueKey(queue.length),
                      style: SavvoText.secondary.resolve(context),
                    ),
                  ),
                  CupertinoButton(
                    padding: const EdgeInsets.only(left: SavvoSpacing.sm),
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Done'),
                  ),
                ],
              ),
              const SizedBox(height: SavvoSpacing.sm),
              AnimatedSize(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 380),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) {
                    final incoming =
                        child.key ==
                        ValueKey(queue.isEmpty ? 'done' : queue.first.id);
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween(
                          begin: Offset(incoming ? 0.35 : -0.35, 0),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: queue.isEmpty
                      ? const _AllDone(key: ValueKey('done'))
                      : _ReviewCard(
                          key: ValueKey(queue.first.id),
                          transaction: queue.first,
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({super.key, required this.transaction});

  final Transaction transaction;

  Future<void> _confirm(BuildContext context, Category category) async {
    HapticFeedback.mediumImpact();
    await applyCategory(context, transaction, category);
  }

  @override
  Widget build(BuildContext context) {
    final t = transaction;
    final card = CupertinoDynamicColor.resolve(SavvoColors.card, context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(SavvoSpacing.md),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(SavvoRadius.card),
          ),
          child: Column(
            children: [
              CategoryTile(category: t.category, size: 48),
              const SizedBox(height: SavvoSpacing.xs),
              Text(
                formatRupees(t.amountPaise),
                style: SavvoText.amountHero
                    .copyWith(fontSize: 36)
                    .resolve(context),
              ),
              Text(t.payee, style: SavvoText.body.resolve(context)),
              Text(
                formatDateTime(t.date),
                style: SavvoText.caption.resolve(context),
              ),
              if (t.rawSms != null) ...[
                const SizedBox(height: SavvoSpacing.sm),
                Text(
                  t.rawSms!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: SavvoText.caption.resolve(context),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: SavvoSpacing.md),
        Text('What was this?', style: SavvoText.sectionHeader.resolve(context)),
        const SizedBox(height: SavvoSpacing.xxs),
        Text(
          'Our guess is highlighted. Tap the right one to confirm.',
          style: SavvoText.caption.resolve(context),
        ),
        const SizedBox(height: SavvoSpacing.sm),
        _CategorySelector(
          guess: t.category,
          onPicked: (c) => _confirm(context, c),
        ),
      ],
    );
  }
}

/// Single-tap selector: the guess starts selected; tapping a chip selects
/// it (it fills in), then confirms a moment later so the choice is seen.
class _CategorySelector extends StatefulWidget {
  const _CategorySelector({required this.guess, required this.onPicked});

  final Category guess;
  final ValueChanged<Category> onPicked;

  @override
  State<_CategorySelector> createState() => _CategorySelectorState();
}

class _CategorySelectorState extends State<_CategorySelector> {
  late Category _selected = widget.guess;
  bool _locked = false;

  Future<void> _pick(Category c) async {
    if (_locked) return;
    _locked = true;
    setState(() => _selected = c);
    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (mounted) widget.onPicked(c);
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: SavvoSpacing.xs,
      runSpacing: SavvoSpacing.xs,
      children: [
        for (final c in Category.all)
          _CategoryChip(
            category: c,
            selected: c == _selected,
            isGuess: c == widget.guess,
            onTap: () => _pick(c),
          ),
      ],
    );
  }
}

/// Pill with a category tile and label. Selected = filled Deep Mint.
class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.category,
    required this.selected,
    required this.isGuess,
    required this.onTap,
  });

  final Category category;
  final bool selected;
  final bool isGuess;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = CupertinoDynamicColor.resolve(SavvoColors.deepMint, context);
    final onAccent = CupertinoDynamicColor.resolve(
      SavvoColors.onAccent,
      context,
    );
    return Pressable(
      onTap: onTap,
      haptic: false,
      child: Semantics(
        button: true,
        selected: selected,
        label: isGuess ? '${category.label}, suggested' : category.label,
        excludeSemantics: true,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.fromLTRB(4, 4, SavvoSpacing.sm, 4),
          decoration: BoxDecoration(
            color: selected
                ? accent
                : CupertinoDynamicColor.resolve(SavvoColors.card, context),
            borderRadius: BorderRadius.circular(SavvoRadius.pill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CategoryTile(category: category, size: 28),
              const SizedBox(width: SavvoSpacing.xs),
              Text(
                category.label,
                style: SavvoText.secondary
                    .copyWith(
                      color: selected ? onAccent : SavvoColors.ink,
                      fontWeight: selected ? FontWeight.w600 : null,
                    )
                    .resolve(context),
              ),
              if (selected) ...[
                const SizedBox(width: SavvoSpacing.xxs),
                Icon(CupertinoIcons.checkmark_alt, size: 16, color: onAccent),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AllDone extends StatelessWidget {
  const _AllDone({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: SavvoSpacing.xl),
      child: Column(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.6, end: 1),
            duration: const Duration(milliseconds: 600),
            curve: Curves.elasticOut,
            builder: (context, s, child) =>
                Transform.scale(scale: s, child: child),
            child: const SavvoLogo(size: 96),
          ),
          const SizedBox(height: SavvoSpacing.md),
          Text('All caught up', style: SavvoText.title.resolve(context)),
          const SizedBox(height: SavvoSpacing.xxs),
          Text(
            'Every payment has a category.',
            style: SavvoText.secondary.resolve(context),
          ),
        ],
      ),
    );
  }
}
