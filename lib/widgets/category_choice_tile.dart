import 'package:flutter/cupertino.dart';

import '../core/theme/theme.dart';
import '../data/models/category.dart';
import '../features/categories/category_editor.dart';
import 'category_tile.dart';
import 'pressable.dart';

/// Width of one tile in a category selector (row or grid).
const double categoryChoiceWidth = 64;

/// One category to pick: its tile and name. The selected one is ringed in
/// Deep Mint and lifts slightly. Used by Quick add's row and the category
/// sheet's grid so both look the same.
class CategoryChoiceTile extends StatelessWidget {
  /// Creates a tile for [category].
  const CategoryChoiceTile({
    super.key,
    required this.category,
    required this.selected,
    required this.onTap,
  });

  /// The category shown.
  final Category category;

  /// Whether it is the current choice.
  final bool selected;

  /// Called when tapped.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = CupertinoDynamicColor.resolve(SavvoColors.deepMint, context);
    final c = category;
    return Pressable(
      haptic: false,
      onTap: onTap,
      child: Semantics(
        button: true,
        selected: selected,
        label: c.label,
        excludeSemantics: true,
        child: SizedBox(
          width: categoryChoiceWidth,
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.all(2),
                transform: Matrix4.translationValues(0, selected ? -2 : 0, 0),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(SavvoRadius.sm + 2),
                  border: Border.all(
                    color: selected ? accent : const Color(0x00000000),
                    width: 2,
                  ),
                ),
                child: CategoryTile(category: c),
              ),
              const SizedBox(height: SavvoSpacing.xxs),
              Text(
                c.label,
                overflow: TextOverflow.ellipsis,
                style: SavvoText.caption
                    .copyWith(
                      fontSize: 11,
                      color: selected ? accent : null,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                    )
                    .resolve(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dashed-looking "+ New" tile that opens the category editor and reports
/// the created category through [onCreated].
class NewCategoryChoiceTile extends StatelessWidget {
  /// Creates the tile.
  const NewCategoryChoiceTile({super.key, required this.onCreated});

  /// Called with the category the user created.
  final ValueChanged<Category> onCreated;

  @override
  Widget build(BuildContext context) {
    final line = CupertinoDynamicColor.resolve(SavvoColors.track, context);
    return Pressable(
      haptic: false,
      onTap: () async {
        final created = await showCategoryEditor(context);
        if (created != null) onCreated(created);
      },
      child: Semantics(
        button: true,
        label: 'New category',
        excludeSemantics: true,
        child: SizedBox(
          width: categoryChoiceWidth,
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                margin: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(SavvoRadius.sm),
                  border: Border.all(color: line, width: 1.5),
                ),
                child: Icon(
                  CupertinoIcons.add,
                  size: 20,
                  color: CupertinoDynamicColor.resolve(
                    SavvoColors.deepMint,
                    context,
                  ),
                ),
              ),
              const SizedBox(height: SavvoSpacing.xxs),
              Text(
                'New',
                style: SavvoText.caption
                    .copyWith(fontSize: 11)
                    .resolve(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
