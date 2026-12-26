import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../core/theme/theme.dart';

/// Asks for a whole-rupee amount in a small dialog and returns it in paise,
/// or null when cancelled or left unreadable. [initialPaise] of 0 starts
/// empty. When [allowClear] is set, a "Remove" action returns 0.
Future<int?> showAmountDialog(
  BuildContext context, {
  required String title,
  String? message,
  int initialPaise = 0,
  bool allowClear = false,
}) async {
  final controller = TextEditingController(
    text: initialPaise == 0 ? '' : (initialPaise ~/ 100).toString(),
  );
  final value = await showCupertinoDialog<String>(
    context: context,
    builder: (context) => CupertinoAlertDialog(
      title: Text(title),
      content: Padding(
        padding: const EdgeInsets.only(top: SavvoSpacing.sm),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (message != null) ...[
              Text(message),
              const SizedBox(height: SavvoSpacing.sm),
            ],
            CupertinoTextField(
              controller: controller,
              decoration: savvoFieldDecoration,
              autofocus: true,
              placeholder: '0',
              prefix: const Padding(
                padding: EdgeInsets.only(left: SavvoSpacing.xs),
                child: Text('₹'),
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            ),
          ],
        ),
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        if (allowClear && initialPaise > 0)
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(context, '0'),
            child: const Text('Remove'),
          ),
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(context, controller.text),
          child: const Text('Save'),
        ),
      ],
    ),
  );
  controller.dispose();
  final rupees = int.tryParse(value?.trim() ?? '');
  if (rupees == null || rupees < 0) return null;
  HapticFeedback.selectionClick();
  return rupees * 100;
}

/// Asks for the monthly income and saves it through [save].
Future<void> editMonthlyIncome(
  BuildContext context, {
  required int currentPaise,
  required Future<void> Function(int paise) save,
}) async {
  final paise = await showAmountDialog(
    context,
    title: 'Monthly income',
    message:
        'Salary or what you usually get each month. Home shows what '
        'is left after spending.',
    initialPaise: currentPaise,
    allowClear: true,
  );
  if (paise != null) await save(paise);
}
