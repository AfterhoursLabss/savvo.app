import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/theme/theme.dart';
import '../../data/app_scope.dart';
import '../../data/category_store.dart';
import '../../data/models/category.dart';
import '../../widgets/category_tile.dart';
import '../../widgets/pressable.dart';
import '../../widgets/toast.dart';
import '../../widgets/savvo_button.dart';

/// Opens the editor to create a category (or edit [existing], a custom one).
/// Returns the saved category, or null if cancelled or deleted.
Future<Category?> showCategoryEditor(
  BuildContext context, {
  Category? existing,
}) {
  return showCupertinoModalPopup<Category>(
    context: context,
    builder: (_) => CategoryEditor(existing: existing),
  );
}

/// Bottom sheet to create or edit a custom category: name, description
/// (required: Savvo uses it to recognise payments), icon and colour, with a
/// live preview. Saving a new category re-checks payments still in Other.
class CategoryEditor extends StatefulWidget {
  /// Creates the editor; [existing] edits a custom category.
  const CategoryEditor({super.key, this.existing});

  /// The category being edited, or null to create one.
  final Category? existing;

  @override
  State<CategoryEditor> createState() => _CategoryEditorState();
}

class _CategoryEditorState extends State<CategoryEditor> {
  late final _name = TextEditingController(text: widget.existing?.label);
  late final _description = TextEditingController(
    text: widget.existing?.description,
  );
  late String _icon = widget.existing?.iconKey ?? 'tag';
  late Color _color = widget.existing?.tileColor ?? SavvoColors.mint;
  bool _saving = false;

  bool get _valid =>
      _name.text.trim().isNotEmpty && _description.text.trim().length >= 3;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_valid || _saving) return;
    setState(() => _saving = true);
    final categories = CategoryScope.read(context);
    final store = AppScope.read(context);
    final navigator = Navigator.of(context);
    final toastContext = navigator.context;
    final existing = widget.existing;
    final Category saved;
    if (existing == null) {
      saved = await categories.add(
        label: _name.text,
        description: _description.text,
        iconKey: _icon,
        color: _color,
      );
    } else {
      saved = existing.copyWith(
        label: _name.text.trim(),
        description: _description.text.trim(),
        iconKey: _icon,
        tileColor: _color,
      );
      await categories.update(saved);
    }
    // The new description may match payments still waiting in Other.
    final moved = await store.recategorize();
    HapticFeedback.mediumImpact();
    navigator.pop(saved);
    if (toastContext.mounted) {
      showToast(
        toastContext,
        moved == 0
            ? '${saved.label} saved'
            : '${saved.label} saved · $moved payment${moved == 1 ? '' : 's'} moved in',
      );
    }
  }

  Future<void> _delete() async {
    final existing = widget.existing!;
    final ok = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text('Delete ${existing.label}?'),
        content: const Text('Its payments will move to Other.'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await CategoryScope.read(context).delete(existing.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final preview = Category(
      id: 'preview',
      label: _name.text.trim().isEmpty ? 'New category' : _name.text.trim(),
      iconKey: _icon,
      tileColor: _color,
      description: _description.text,
      isCustom: true,
    );
    final accent = CupertinoDynamicColor.resolve(SavvoColors.deepMint, context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      decoration: BoxDecoration(
        color: CupertinoDynamicColor.resolve(SavvoColors.background, context),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(SavvoRadius.sheet),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            SavvoSpacing.lg,
            SavvoSpacing.md,
            SavvoSpacing.lg,
            SavvoSpacing.lg + bottomInset,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CategoryTile(category: preview, size: 44),
                  const SizedBox(width: SavvoSpacing.sm),
                  Expanded(
                    child: Text(
                      widget.existing == null
                          ? 'New category'
                          : 'Edit category',
                      style: SavvoText.title.resolve(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: SavvoSpacing.md),
              CupertinoTextField(
                controller: _name,
                decoration: savvoFieldDecoration,
                autofocus: widget.existing == null,
                placeholder: 'Name, e.g. Pets',
                maxLength: 24,
                padding: const EdgeInsets.all(SavvoSpacing.sm),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: SavvoSpacing.sm),
              CupertinoTextField(
                controller: _description,
                decoration: savvoFieldDecoration,
                placeholder:
                    'What goes here? Shops, apps, words: e.g. Supertails, vet, '
                    'dog food, grooming',
                minLines: 2,
                maxLines: 4,
                padding: const EdgeInsets.all(SavvoSpacing.sm),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: SavvoSpacing.xxs),
              Text(
                'Required. Savvo matches payees against these words to file '
                'payments here automatically.',
                style: SavvoText.caption.resolve(context),
              ),
              const SizedBox(height: SavvoSpacing.md),
              Text('Icon', style: SavvoText.sectionHeader.resolve(context)),
              const SizedBox(height: SavvoSpacing.xs),
              Wrap(
                spacing: SavvoSpacing.xs,
                runSpacing: SavvoSpacing.xs,
                children: [
                  for (final e in categoryIcons.entries)
                    Pressable(
                      haptic: false,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _icon = e.key);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: e.key == _icon ? _color : null,
                          borderRadius: BorderRadius.circular(SavvoRadius.sm),
                          border: Border.all(
                            color: e.key == _icon
                                ? accent
                                : CupertinoDynamicColor.resolve(
                                    SavvoColors.track,
                                    context,
                                  ),
                            width: e.key == _icon ? 2 : 1,
                          ),
                        ),
                        child: Icon(
                          e.value,
                          size: 20,
                          color: e.key == _icon
                              ? SavvoColors.onTile
                              : CupertinoDynamicColor.resolve(
                                  SavvoColors.inkSecondary,
                                  context,
                                ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: SavvoSpacing.md),
              Text('Colour', style: SavvoText.sectionHeader.resolve(context)),
              const SizedBox(height: SavvoSpacing.xs),
              Wrap(
                spacing: SavvoSpacing.sm,
                children: [
                  for (final c in SavvoColors.tilePalette)
                    Pressable(
                      haptic: false,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _color = c);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: c == _color
                                ? accent
                                : const Color(0x00000000),
                            width: 3,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: SavvoSpacing.lg),
              SavvoButton(
                label: _valid
                    ? (widget.existing == null ? 'Add category' : 'Save')
                    : 'Add a name and description',
                loading: _saving,
                onPressed: _valid ? _save : null,
              ),
              if (widget.existing != null)
                CupertinoButton(
                  onPressed: _delete,
                  child: const Text(
                    'Delete category',
                    style: TextStyle(color: CupertinoColors.systemRed),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
