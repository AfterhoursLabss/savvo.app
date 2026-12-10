import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../data/month_cycle.dart';
import '../../core/theme/theme.dart';
import '../../data/settings_store.dart';
import '../../widgets/amount_dialog.dart';

/// Asks for the monthly budget and saves it. With no budget saved yet and an
/// income set, it suggests 70% of the income.
Future<void> editMonthlyBudget(BuildContext context) async {
  final settings = SettingsScope.read(context);
  final paise = await showAmountDialog(
    context,
    title: 'Monthly budget',
    initialPaise: !settings.hasBudget && settings.hasIncome
        ? (settings.monthlyIncomePaise * 0.7 / 100000).round() * 100000
        : settings.monthlyBudgetPaise,
  );
  if (paise != null) await settings.setMonthlyBudget(paise);
}

/// Asks for the day the money month starts (salary day) and saves it.
Future<void> editMonthStartDay(BuildContext context) async {
  final settings = SettingsScope.read(context);
  var day = settings.savedMonthStartDay;
  final ok = await showCupertinoModalPopup<bool>(
    context: context,
    builder: (context) => Container(
      height: 340,
      color: CupertinoDynamicColor.resolve(SavvoColors.background, context),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Row(
              children: [
                CupertinoButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                const Spacer(),
                CupertinoButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Done'),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: SavvoSpacing.lg),
              child: Text(
                'Set this to your salary day. Home, your budget and income '
                'then count from that day to the day before the next one.',
                textAlign: TextAlign.center,
                style: SavvoText.caption.resolve(context),
              ),
            ),
            Expanded(
              child: CupertinoPicker(
                itemExtent: 36,
                scrollController: FixedExtentScrollController(
                  initialItem: day - 1,
                ),
                onSelectedItemChanged: (i) {
                  HapticFeedback.selectionClick();
                  day = i + 1;
                },
                children: [
                  for (var d = 1; d <= 28; d++)
                    Center(
                      child: Text(d == 1 ? '1st (calendar month)' : ordinal(d)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
  if (ok == true) await settings.setMonthStartDay(day);
}
