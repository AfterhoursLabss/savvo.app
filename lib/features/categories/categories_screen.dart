import 'package:flutter/cupertino.dart';

import '../../core/theme/theme.dart';
import '../../data/category_store.dart';
import '../../data/models/category.dart';
import '../../widgets/category_tile.dart';
import '../../widgets/section_note.dart';
import 'category_editor.dart';
import '../unlocks/unlock_flow.dart';
import '../unlocks/unlocks.dart';

/// Opens the categories list on the current tab.
void openCategoriesScreen(BuildContext context) {
  Navigator.of(
    context,
  ).push(CupertinoPageRoute<void>(builder: (_) => const CategoriesScreen()));
}

/// All categories: the user's own (tap to edit, + to add) and the
/// built-ins, each with the description Savvo matches payments against.
class CategoriesScreen extends StatelessWidget {
  /// Creates the screen.
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = CategoryScope.of(context);
    final custom = store.custom;
    final open = isUnlocked(context, Unlock.customCategories);
    void add() => whenUnlocked(
      context,
      Unlock.customCategories,
      () => showCategoryEditor(context),
    );

    return CupertinoPageScaffold(
      backgroundColor: SavvoColors.groupedBackground,
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Categories'),
        previousPageTitle: 'Settings',
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: add,
          child: Icon(
            open ? CupertinoIcons.add : CupertinoIcons.lock_fill,
            semanticLabel: open ? 'New category' : 'New category, locked',
          ),
        ),
      ),
      child: SafeArea(
        child: ListView(
          children: [
            CupertinoListSection.insetGrouped(
              header: const Text('Your categories'),
              footer: const SectionNote(
                'Payments are filed here automatically when the payee matches '
                'words in the description.',
              ),
              children: [
                for (final c in custom)
                  _CategoryRow(
                    category: c,
                    onTap: () => showCategoryEditor(context, existing: c),
                  ),
                CupertinoListTile(
                  leading: Icon(
                    CupertinoIcons.add_circled_solid,
                    color: CupertinoDynamicColor.resolve(
                      SavvoColors.deepMint,
                      context,
                    ),
                  ),
                  title: const Text('New category'),
                  additionalInfo: open
                      ? null
                      : const LockedInfo(Unlock.customCategories),
                  onTap: add,
                ),
              ],
            ),
            CupertinoListSection.insetGrouped(
              header: const Text('Built-in'),
              children: [
                for (final c in Category.builtIns) _CategoryRow(category: c),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.category, this.onTap});

  final Category category;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return CupertinoListTile(
      leading: CategoryTile(category: category, size: 30),
      leadingSize: 30,
      title: Text(category.label),
      subtitle: Text(category.description, maxLines: 2),
      trailing: onTap == null ? null : const CupertinoListTileChevron(),
      onTap: onTap,
    );
  }
}
