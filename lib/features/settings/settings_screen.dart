import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;

import '../../core/app_version.dart';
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
import '../permissions/permissions_screen.dart';
import '../reminders/reminder_settings_section.dart';
import '../sms/sms_settings_section.dart';
import '../sms/sms_sync.dart';
import '../../widgets/sliver_bottom_inset.dart';
import '../../widgets/section_note.dart';
import '../unlocks/unlock_flow.dart';
import '../unlocks/unlocks.dart';
import 'money_editors.dart';
import 'widgets/appearance_picker.dart';
import 'widgets/font_picker.dart';

/// Settings tab: appearance (System / Light / Dark), text style (Savvo or
/// System), monthly income and budget, permissions (on their own page),
/// notifications, data and about.
///
/// Rows marked "Soon" are placeholders for later build steps (bank SMS,
/// iPhone Shortcut, export, backup) so the layout is settled early.
class SettingsScreen extends StatelessWidget {
  /// Creates the Settings tab.
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    CategoryScope.of(context); // rebuild when categories change
    final permissions = permissionCount(context);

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
                    additionalInfo: settings.isUnlocked(Unlock.paydayMonth.name)
                        ? Text(
                            settings.monthStartDay == 1
                                ? '1st'
                                : '${ordinal(settings.monthStartDay)} (salary day)',
                          )
                        : const LockedInfo(Unlock.paydayMonth),
                    trailing: const CupertinoListTileChevron(),
                    onTap: () => whenUnlocked(
                      context,
                      Unlock.paydayMonth,
                      () => editMonthStartDay(context),
                    ),
                  ),
                  CupertinoListTile(
                    title: const Text('Monthly budget'),
                    additionalInfo: settings.isUnlocked(Unlock.budget.name)
                        ? Text(formatRupees(settings.monthlyBudgetPaise))
                        : const LockedInfo(Unlock.budget),
                    trailing: const CupertinoListTileChevron(),
                    onTap: () => whenUnlocked(
                      context,
                      Unlock.budget,
                      () => editMonthlyBudget(context),
                    ),
                  ),
                ],
              ),
              CupertinoListSection.insetGrouped(
                header: const Text('Payments'),
                children: [
                  if (defaultTargetPlatform == TargetPlatform.iOS)
                    const _SoonTile(title: 'iPhone Shortcut setup'),
                  if (permissions.total > 0)
                    CupertinoListTile(
                      leading: const Icon(CupertinoIcons.lock_shield),
                      title: const Text('Permissions'),
                      additionalInfo: Text(
                        permissions.on == permissions.total
                            ? 'All on'
                            : '${permissions.on} of ${permissions.total} on',
                      ),
                      trailing: const CupertinoListTileChevron(),
                      onTap: () => openPermissionsScreen(context),
                    ),
                  CupertinoListTile(
                    leading: const Icon(CupertinoIcons.square_grid_2x2),
                    title: const Text('Categories'),
                    additionalInfo: Text('${Category.all.length}'),
                    trailing: const CupertinoListTileChevron(),
                    onTap: () => openCategoriesScreen(context),
                  ),
                  if (SmsScope.of(context).hasAccess) ...const [
                    BanksTile(),
                    ScanSmsTile(),
                  ],
                ],
              ),
              const ReminderSettingsSection(),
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
                footer: const SectionNote(
                  'Usage stats never include your messages, payees or amounts.',
                ),
                children: [
                  CupertinoListTile(
                    leading: const Icon(CupertinoIcons.chart_bar),
                    title: const Text('Share usage stats'),
                    trailing: CupertinoSwitch(
                      value: settings.usageStats,
                      activeTrackColor: CupertinoDynamicColor.resolve(
                        SavvoColors.deepMint,
                        context,
                      ),
                      onChanged: (on) {
                        HapticFeedback.selectionClick();
                        settings.setUsageStats(on: on);
                      },
                    ),
                  ),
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
                children: const [_VersionTile()],
              ),
            ],
          ),
          const SliverBottomInset(),
        ],
      ),
    );
  }
}

/// Settings > About > Version: the installed version from [AppVersion], so
/// it always matches the build.
class _VersionTile extends StatelessWidget {
  const _VersionTile();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: AppVersion.load(),
      builder: (context, snap) => CupertinoListTile(
        title: const Text('Version'),
        additionalInfo: Text(snap.data ?? ''),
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
