import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../core/format/rupee_input.dart';
import '../core/theme/theme.dart';
import 'savvo_button.dart';
import 'savvo_sheet.dart';

/// Asks for a whole-rupee amount and returns it in paise, or null when it's
/// closed without saving. [initialPaise] of 0 starts empty. When [allowClear]
/// is set and there is an amount, "Remove" returns 0.
Future<int?> showAmountSheet(
  BuildContext context, {
  required String title,
  String? message,
  int initialPaise = 0,
  bool allowClear = false,
}) => showCupertinoModalPopup<int>(
  context: context,
  builder: (_) => _AmountSheet(
    title: title,
    message: message,
    initialPaise: initialPaise,
    allowClear: allowClear,
  ),
);

class _AmountSheet extends StatefulWidget {
  const _AmountSheet({
    required this.title,
    required this.message,
    required this.initialPaise,
    required this.allowClear,
  });

  final String title;
  final String? message;
  final int initialPaise;
  final bool allowClear;

  @override
  State<_AmountSheet> createState() => _AmountSheetState();
}

class _AmountSheetState extends State<_AmountSheet> {
  static final _figure = SavvoText.amountHero.copyWith(fontSize: 40);

  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    final text = RupeeInputFormatter.textFor(widget.initialPaise);
    // Selected, so typing replaces it.
    _controller = TextEditingController.fromValue(
      TextEditingValue(
        text: text,
        selection: TextSelection(baseOffset: 0, extentOffset: text.length),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int? get _paise => RupeeInputFormatter.paiseFrom(_controller.text);

  void _close(int? paise) {
    if (paise == null) return;
    HapticFeedback.mediumImpact();
    Navigator.of(context).pop(paise);
  }

  @override
  Widget build(BuildContext context) {
    final empty = _paise == null;
    final figure = _figure.resolve(context);
    return SavvoSheet(
      title: widget.title,
      message: widget.message,
      actions: [
        SavvoButton(
          label: empty ? 'Add an amount to save' : 'Save',
          onPressed: empty ? null : () => _close(_paise),
        ),
        if (widget.allowClear && widget.initialPaise > 0)
          SheetTextButton(label: 'Remove', onPressed: () => _close(0)),
      ],
      child: CupertinoTextField(
        controller: _controller,
        autofocus: true,
        decoration: savvoFieldDecoration,
        padding: const EdgeInsets.fromLTRB(
          SavvoSpacing.xxs,
          SavvoSpacing.sm,
          SavvoSpacing.md,
          SavvoSpacing.sm,
        ),
        // Small and raised, like in RupeeFigure.
        crossAxisAlignment: CrossAxisAlignment.start,
        prefix: Padding(
          padding: const EdgeInsets.only(
            left: SavvoSpacing.md,
            top: SavvoSpacing.md,
          ),
          child: Text(
            '₹',
            style: SavvoText.body
                .copyWith(fontSize: _figure.fontSize! * 0.52, height: 1)
                .resolve(context),
          ),
        ),
        placeholder: '0',
        placeholderStyle: figure.copyWith(
          color: CupertinoDynamicColor.resolve(
            SavvoColors.inkSecondary,
            context,
          ).withValues(alpha: 0.5),
        ),
        style: figure,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.done,
        inputFormatters: const [RupeeInputFormatter()],
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _close(_paise),
      ),
    );
  }
}

/// Asks for the monthly income and saves it through [save].
Future<void> editMonthlyIncome(
  BuildContext context, {
  required int currentPaise,
  required Future<void> Function(int paise) save,
}) async {
  final paise = await showAmountSheet(
    context,
    title: 'Monthly income',
    message:
        'Your salary, or what you usually get each month. Home shows what\'s '
        'left after spending.',
    initialPaise: currentPaise,
    allowClear: true,
  );
  if (paise != null) await save(paise);
}
