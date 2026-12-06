import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;

import '../app_usage/usage_settings_section.dart';
import '../../core/format/currency.dart';
import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../data/category_store.dart';
import '../../data/models/category.dart';
import '../../data/month_cycle.dart';
import '../../data/settings_store.dart';
import '../../widgets/amount_dialog.dart';
import '../../widgets/savvo_mark.dart';
import '../../widgets/savvo_wordmark.dart';
import '../categories/categories_screen.dart';
import '../export/export_screen.dart';
import '../notifications/notification_settings_section.dart';
import '../sms/sms_settings_section.dart';
import '../../widgets/sliver_bottom_inset.dart';
import 'widgets/appearance_picker.dart';
import 'widgets/font_picker.dart';

/// Settings tab: appearance (System / Light / Dark), text style (Savvo or
/// System), monthly income and budget, data and privacy, and about.
///
/// Rows marked "Soon" are placeholders for later build steps (bank SMS,
/// iPhone Shortcut, export, backup) so the layout is settled early.
class SettingsScreen extends StatelessWidget {
  /// Creates the Settings tab.
  const SettingsScreen({super.key});

  Future<void> _editBudget(BuildContext context) async {
    final settings = SettingsScope.read(context);
    final paise = await showAmountDialog(
      context,
      title: 'Monthly budget',
      initialPaise: settings.monthlyBudgetPaise,
    );
    if (paise != null) await settings.setMonthlyBudget(paise);
  }

  Future<void> _editStartDay(BuildContext context) async {
    final settings = SettingsScope.read(context);
    var day = settings.monthStartDay;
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
                padding: const EdgeInsets.symmetric(
                  horizontal: SavvoSpacing.lg,
                ),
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
                        child: Text(
                          d == 1 ? '1st (calendar month)' : ordinal(d),
                        ),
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

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    CategoryScope.of(context); // rebuild when categories change

    return CupertinoPageScaffold(
      child: CustomScrollView(
        slivers: [
          const CupertinoSliverNavigationBar(largeTitle: Text('Settings')),
          SliverList.list(
            children: [
              CupertinoListSection.insetGrouped(
                header: const Text('Appearance'),
                children: const [AppearancePicker()],
              ),
              CupertinoListSection.insetGrouped(
                header: const Text('Text style'),
                children: const [FontPicker()],
              ),
              CupertinoListSection.insetGrouped(
                header: const Text('Money'),
                children: [
                  CupertinoListTile(
                    title: const Text('Monthly income'),
                    additionalInfo: Text(
                      settings.hasIncome
                          ? formatRupees(settings.monthlyIncomePaise)
                          : 'Not set',
                    ),
                    trailing: const CupertinoListTileChevron(),
                    onTap: () => editMonthlyIncome(
                      context,
                      currentPaise: settings.monthlyIncomePaise,
                      save: settings.setMonthlyIncome,
                    ),
                  ),
                  CupertinoListTile(
                    title: const Text('Month starts on'),
                    additionalInfo: Text(
                      settings.monthStartDay == 1
                          ? '1st'
                          : '${ordinal(settings.monthStartDay)} (salary day)',
                    ),
                    trailing: const CupertinoListTileChevron(),
                    onTap: () => _editStartDay(context),
                  ),
                  CupertinoListTile(
                    title: const Text('Monthly budget'),
                    additionalInfo: Text(
                      formatRupees(settings.monthlyBudgetPaise),
                    ),
                    trailing: const CupertinoListTileChevron(),
                    onTap: () => _editBudget(context),
                  ),
                ],
              ),
              const SmsSettingsSection(),
              const NotificationSettingsSection(),
              const UsageSettingsSection(),
              CupertinoListSection.insetGrouped(
                header: const Text('Payments'),
                children: [
                  if (defaultTargetPlatform == TargetPlatform.iOS)
                    const _SoonTile(title: 'iPhone Shortcut setup'),
                  CupertinoListTile(
                    leading: const Icon(CupertinoIcons.square_grid_2x2),
                    title: const Text('Categories'),
                    additionalInfo: Text('${Category.all.length}'),
                    trailing: const CupertinoListTileChevron(),
                    onTap: () => openCategoriesScreen(context),
                  ),
                ],
              ),
              CupertinoListSection.insetGrouped(
                header: const Text('Help'),
                children: [
                  CupertinoListTile(
                    leading: const Icon(CupertinoIcons.sparkles),
                    title: const Text('Take the tour again'),
                    trailing: const CupertinoListTileChevron(),
                    onTap: () => settings.setTourDone(done: false),
                  ),
                  if (settings.questsHidden)
                    CupertinoListTile(
                      leading: const Icon(CupertinoIcons.bolt),
                      title: const Text('Show getting-started quests'),
                      trailing: const CupertinoListTileChevron(),
                      onTap: () => settings.setQuestsHidden(hidden: false),
                    ),
                ],
              ),
              CupertinoListSection.insetGrouped(
                header: const Text('Data'),
                footer: const Text(
                  'Your payments stay on this phone unless you turn on backup.',
                ),
                children: [
                  CupertinoListTile(
                    leading: const Icon(CupertinoIcons.square_arrow_up),
                    title: const Text('Export to Excel or PDF'),
                    trailing: const CupertinoListTileChevron(),
                    onTap: () => openExportScreen(context),
                  ),
                  const _SoonTile(
                    title: 'Backup',
                    leading: Icon(CupertinoIcons.cloud),
                  ),
                ],
              ),
              const _BrandHeader(),
              CupertinoListSection.insetGrouped(
                header: const Text('About'),
                children: const [
                  CupertinoListTile(
                    title: Text('Version'),
                    additionalInfo: Text('0.1.0'),
                  ),
                ],
              ),
            ],
          ),
          const SliverBottomInset(),
        ],
      ),
    );
  }
}

/// A row for a feature that is planned but not built yet.
class _SoonTile extends StatelessWidget {
  const _SoonTile({required this.title, this.leading});

  final String title;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return CupertinoListTile(
      leading: leading,
      title: Text(title),
      additionalInfo: const Text('Soon'),
    );
  }
}

/// Logo, wordmark (with what Savvo is) and tagline above the About section. Tap the logo and
/// its tick dips and rises.
class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: SavvoSpacing.xl),
      child: Column(
        children: [
          const SavvoLogo(size: 88),
          const SizedBox(height: SavvoSpacing.sm),
          const SavvoWordmark(),
          const SizedBox(height: SavvoSpacing.xs),
          Text(
            AppStrings.appTagline,
            style: SavvoText.caption.resolve(context),
          ),
        ],
      ),
    );
  }
}
