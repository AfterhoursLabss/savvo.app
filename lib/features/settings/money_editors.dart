import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/theme/theme.dart';
import '../../data/month_cycle.dart';
import '../../data/settings_store.dart';
import '../../widgets/amount_sheet.dart';
import '../../widgets/savvo_sheet.dart';

/// Asks for the monthly budget and saves it. With no budget saved yet and an
/// income set, it suggests 70% of the income.
Future<void> editMonthlyBudget(BuildContext context) async {
  final settings = SettingsScope.read(context);
  final suggest = !settings.hasBudget && settings.hasIncome;
  final paise = await showAmountSheet(
    context,
    title: 'Monthly budget',
    message: suggest
        ? 'We started with 70% of your income. Change it to what suits you.'
        : 'What you\'d like to stay within each month.',
    initialPaise: suggest
        ? (settings.monthlyIncomePaise * 0.7 / 100000).round() * 100000
        : settings.monthlyBudgetPaise,
  );
  if (paise != null) await settings.setMonthlyBudget(paise);
}

/// Asks for the day the money month starts (salary day) and saves it.
Future<void> editMonthStartDay(BuildContext context) async {
  final settings = SettingsScope.read(context);
  var day = settings.savedMonthStartDay;
  final picked = await showWheelSheet<int>(
    context,
    title: 'Month starts on',
    message:
        'Set this to your salary day. Home, your budget and income then count '
        'from that day to the day before the next one.',
    initial: day,
    action: 'Save',
    wheel: (context, onChanged) => Container(
      height: sheetWheelHeight,
      // One wide column: its rules line up with the button.
      margin: const EdgeInsets.symmetric(horizontal: SavvoSpacing.sm),
      child: CupertinoPicker(
        itemExtent: 40,
        selectionOverlay: const WheelRules(),
        scrollController: FixedExtentScrollController(initialItem: day - 1),
        onSelectedItemChanged: (i) {
          HapticFeedback.selectionClick();
          day = i + 1;
          onChanged(day);
        },
        children: [
          for (var d = 1; d <= 28; d++)
            Center(child: Text(d == 1 ? '1st (calendar month)' : ordinal(d))),
        ],
      ),
    ),
  );
  if (picked != null) await settings.setMonthStartDay(picked);
}
