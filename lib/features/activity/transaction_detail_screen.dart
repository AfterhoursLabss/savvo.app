import 'package:flutter/cupertino.dart';

import '../../core/format/currency.dart';
import '../../core/format/date.dart';
import '../../core/theme/theme.dart';
import '../../data/app_scope.dart';
import '../../data/models/transaction.dart';
import '../../widgets/category_picker.dart';
import '../categories/apply_category.dart';
import '../../widgets/category_tile.dart';
import '../../widgets/flow_arrow.dart';
import '../../widgets/transaction_row.dart' show categoryHeroTag;
import 'activity_screen.dart' show deleteWithUndo;
import '../../widgets/savvo_button.dart';
import '../../widgets/section_note.dart';

/// Opens the detail screen for the transaction with [id] on the current
/// tab's navigation stack.
void openTransactionDetail(BuildContext context, String id) {
  Navigator.of(context).push(
    CupertinoPageRoute<void>(
      builder: (_) => TransactionDetailScreen(transactionId: id),
    ),
  );
}

/// One payment in full: amount, payee, category, date, source, note and the
/// original SMS. Paid or received comes from the SMS (shown with an arrow);
/// only the category and note can be changed here.
///
/// Looks the transaction up by id on every build, so edits made elsewhere
/// show immediately; if it gets deleted the screen closes.
class TransactionDetailScreen extends StatelessWidget {
  /// Creates the detail screen for [transactionId].
  const TransactionDetailScreen({super.key, required this.transactionId});

  /// Id of the transaction to show.
  final String transactionId;

  Future<void> _pickCategory(BuildContext context, Transaction t) async {
    final choice = await showCategoryPicker(context, current: t.category);
    final picked = choice?.category;
    if (picked == null || !context.mounted) return;
    await applyCategory(context, t, picked);
  }

  Future<void> _editNote(BuildContext context, Transaction t) async {
    final store = AppScope.read(context);
    final controller = TextEditingController(text: t.note);
    final note = await showCupertinoDialog<String>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Note'),
        content: Padding(
          padding: const EdgeInsets.only(top: SavvoSpacing.sm),
          child: CupertinoTextField(
            controller: controller,
            autofocus: true,
            placeholder: 'Add a note',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (note != null) await store.update(t.copyWith(note: note));
  }

  /// Closes the screen and deletes [t], offering Undo in a toast.
  void _delete(BuildContext context, Transaction t) {
    final navigator = Navigator.of(context);
    final toastContext = navigator.context;
    navigator.pop();
    deleteWithUndo(toastContext, t);
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = store.byId(transactionId);
    if (t == null) {
      return const CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(),
        child: Center(child: Text('This payment was deleted.')),
      );
    }

    final amount = formatRupees(t.amountPaise, showPaise: true);

    return CupertinoPageScaffold(
      backgroundColor: SavvoColors.groupedBackground,
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Payment'),
        previousPageTitle: 'Back',
      ),
      child: SafeArea(
        child: ListView(
          children: [
            const SizedBox(height: SavvoSpacing.xl),
            Center(
              child: Hero(
                tag: categoryHeroTag(t.id),
                child: CategoryTile(category: t.category, size: 56),
              ),
            ),
            const SizedBox(height: SavvoSpacing.sm),
            Center(
              child: Text(
                t.isDebit ? amount : '+$amount',
                style: SavvoText.amountHero
                    .copyWith(
                      color: t.excluded
                          ? SavvoColors.inkSecondary
                          : t.isDebit
                          ? null
                          : SavvoColors.deepMint,
                      decoration: t.excluded
                          ? TextDecoration.lineThrough
                          : null,
                    )
                    .resolve(context),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FlowArrow(direction: t.direction, size: 16),
                const SizedBox(width: SavvoSpacing.xxs),
                Flexible(
                  child: Text(
                    '${t.isDebit ? 'Paid to' : 'Received from'} ${t.payee}',
                    style: SavvoText.secondary.resolve(context),
                  ),
                ),
              ],
            ),
            if (t.excluded)
              Center(
                child: Text(
                  'Not counted: money moved between your own accounts',
                  style: SavvoText.caption.resolve(context),
                ),
              ),
            if (t.needsReview)
              Padding(
                padding: const EdgeInsets.only(top: SavvoSpacing.md),
                child: Center(
                  child: SavvoButton(
                    label: 'Looks right',
                    icon: CupertinoIcons.checkmark_alt,
                    style: SavvoButtonStyle.tinted,
                    compact: true,
                    expand: false,
                    onPressed: () =>
                        store.update(t.copyWith(needsReview: false)),
                  ),
                ),
              ),
            CupertinoListSection.insetGrouped(
              children: [
                CupertinoListTile(
                  title: const Text('Category'),
                  additionalInfo: Text(t.category.label),
                  trailing: const CupertinoListTileChevron(),
                  onTap: () => _pickCategory(context, t),
                ),
                CupertinoListTile(
                  title: const Text('Date'),
                  additionalInfo: Text(formatDateTime(t.date)),
                ),
                CupertinoListTile(
                  title: const Text('Logged from'),
                  additionalInfo: Text(t.sourceLabel),
                ),
                CupertinoListTile(
                  title: const Text('Note'),
                  additionalInfo: Text(
                    (t.note?.isEmpty ?? true) ? 'Add' : t.note!,
                  ),
                  trailing: const CupertinoListTileChevron(),
                  onTap: () => _editNote(context, t),
                ),
              ],
            ),
            if (t.rawSms != null)
              CupertinoListSection.insetGrouped(
                header: const Text('Original SMS'),
                footer: const SectionNote('Stays on this phone.'),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(SavvoSpacing.md),
                    child: Text(
                      t.rawSms!,
                      style: SavvoText.secondary.resolve(context),
                    ),
                  ),
                ],
              ),
            if (t.rawNotification != null)
              CupertinoListSection.insetGrouped(
                header: Text('${t.app ?? 'Payment app'} notification'),
                footer: const SectionNote('Stays on this phone.'),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(SavvoSpacing.md),
                    child: Text(
                      t.rawNotification!,
                      style: SavvoText.secondary.resolve(context),
                    ),
                  ),
                ],
              ),
            CupertinoListSection.insetGrouped(
              children: [
                CupertinoListTile(
                  title: Text(
                    'Delete payment',
                    style: const TextStyle(
                      color: SavvoColors.overBudget,
                    ).resolve(context),
                  ),
                  onTap: () => _delete(context, t),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
