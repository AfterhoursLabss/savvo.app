import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../core/theme/theme.dart';
import '../data/models/category.dart';
import 'category_choice_tile.dart';

/// Shows a sheet with every category as a grid of tiles (the same tiles
/// as Quick add) and returns the one picked, or null if dismissed. Fits on
/// one screen; only scrolls if there are many custom categories.
///
/// [current] is ringed. When [allowAll] is true an "All" tile comes first
/// and picking it returns [CategoryChoice.all]; otherwise a "+ New" tile
/// comes last and creates a category.
Future<CategoryChoice?> showCategoryPicker(
  BuildContext context, {
  Category? current,
  bool allowAll = false,
  String title = 'Category',
}) {
  return showCupertinoModalPopup<CategoryChoice>(
    context: context,
    builder: (context) =>
        _CategorySheet(current: current, allowAll: allowAll, title: title),
  );
}

class _CategorySheet extends StatelessWidget {
  const _CategorySheet({
    required this.current,
    required this.allowAll,
    required this.title,
  });

  final Category? current;
  final bool allowAll;
  final String title;

  void _pick(BuildContext context, CategoryChoice choice) {
    HapticFeedback.selectionClick();
    Navigator.pop(context, choice);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      decoration: BoxDecoration(
        color: CupertinoDynamicColor.resolve(SavvoColors.background, context),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(SavvoRadius.sheet),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SavvoSpacing.lg,
                SavvoSpacing.xs,
                SavvoSpacing.xs,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(title, style: SavvoText.title.resolve(context)),
                  ),
                  CupertinoButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  SavvoSpacing.md,
                  SavvoSpacing.xs,
                  SavvoSpacing.md,
                  SavvoSpacing.lg,
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: SavvoSpacing.xxs,
                  runSpacing: SavvoSpacing.sm,
                  children: [
                    if (allowAll)
                      _AllTile(
                        selected: current == null,
                        onTap: () => _pick(context, CategoryChoice.all),
                      ),
                    for (final c in Category.all)
                      CategoryChoiceTile(
                        category: c,
                        selected: c == current,
                        onTap: () => _pick(context, CategoryChoice(c)),
                      ),
                    if (!allowAll)
                      NewCategoryChoiceTile(
                        onCreated: (c) => _pick(context, CategoryChoice(c)),
                      ),
                    // Keeps the last row left-aligned under spaceBetween.
                    for (var i = 0; i < 4; i++)
                      const SizedBox(width: categoryChoiceWidth),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "All" tile for filter use.
class _AllTile extends StatelessWidget {
  const _AllTile({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => CategoryChoiceTile(
    category: const Category(
      id: 'all',
      label: 'All',
      iconKey: 'grid',
      tileColor: SavvoColors.neutralTile,
      description: 'Every category',
    ),
    selected: selected,
    onTap: onTap,
  );
}

/// Result of [showCategoryPicker]: a specific category, or "all" when the
/// picker was used as a filter.
class CategoryChoice {
  /// A specific category.
  const CategoryChoice(Category this.category);

  const CategoryChoice._all() : category = null;

  /// The "All categories" option.
  static const all = CategoryChoice._all();

  /// The picked category, or null for "all".
  final Category? category;
}
