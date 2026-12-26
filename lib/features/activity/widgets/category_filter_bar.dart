import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/theme.dart';
import '../../../data/models/category.dart';
import '../../../widgets/category_tile.dart';
import '../../../widgets/pressable.dart';

/// Horizontally scrolling row of filter pills: "All" plus one per category.
/// The selected pill fills with Deep Mint; changes animate.
class CategoryFilterBar extends StatelessWidget {
  /// Creates the bar. [selected] null means "All".
  const CategoryFilterBar({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  /// Current filter, or null for all categories.
  final Category? selected;

  /// Called with the new filter (null = all).
  final ValueChanged<Category?> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: SavvoSpacing.md),
        children: [
          _Pill(
            label: 'All',
            selected: selected == null,
            onTap: () => onChanged(null),
          ),
          for (final c in Category.all)
            _Pill(
              label: c.label,
              category: c,
              selected: selected == c,
              onTap: () => onChanged(selected == c ? null : c),
            ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.category,
  });

  final String label;
  final Category? category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = CupertinoDynamicColor.resolve(SavvoColors.deepMint, context);
    final card = CupertinoDynamicColor.resolve(SavvoColors.card, context);
    final onAccent = CupertinoDynamicColor.resolve(
      SavvoColors.onAccent,
      context,
    );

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
              height: 36,
              padding: EdgeInsets.only(
                left: category == null ? SavvoSpacing.md : 4,
                right: SavvoSpacing.md,
              ),
              decoration: BoxDecoration(
                color: selected ? accent : card,
                borderRadius: BorderRadius.circular(SavvoRadius.pill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (category != null) ...[
                    CategoryTile(category: category!, size: 28),
                    const SizedBox(width: SavvoSpacing.xs),
                  ],
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 220),
                    // Replaces the inherited style, so the app font is merged back in.
                    style: DefaultTextStyle.of(context).style.merge(
                      SavvoText.secondary
                          .copyWith(
                            fontWeight: FontWeight.w600,
                            color: selected ? onAccent : SavvoColors.ink,
                          )
                          .resolve(context),
                    ),
                    child: Text(label),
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
