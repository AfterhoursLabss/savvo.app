import 'package:flutter/cupertino.dart';

import '../../core/theme/theme.dart';
import '../../data/settings_store.dart';
import '../tour/progress.dart';

/// Features that unlock with XP. Stored by name: never rename a value.
enum Unlock {
  /// Monthly budget: the ring on Home, budget nudges, the Budget Keeper badge.
  budget,

  /// Making your own categories (the built-in ones are always there).
  customCategories,

  /// Months that start on your salary day.
  paydayMonth,

  /// Week / Month / Year in Insights, and earlier periods.
  insightsHistory,
}

/// One unlockable feature: what it is and the XP milestone that opens it.
class UnlockInfo {
  /// Creates an entry.
  const UnlockInfo({
    required this.unlock,
    required this.title,
    required this.blurb,
    required this.xp,
    required this.icon,
    required this.tint,
  });

  /// Which feature.
  final Unlock unlock;

  /// Short name ("Monthly budget").
  final String title;

  /// One sentence on what it gives you.
  final String blurb;

  /// XP needed to claim it. XP is never spent: claiming only marks it open.
  final int xp;

  /// Its icon.
  final IconData icon;

  /// Badge colour once unlocked.
  final Color tint;

  /// Settings id ([SettingsStore.unlock]).
  String get id => unlock.name;
}

/// Every unlock, in the order the milestones come. The last one must stay
/// within [guaranteedXp] so everyone can open everything in their first
/// sessions (see the test).
const unlockCatalog = [
  UnlockInfo(
    unlock: Unlock.budget,
    title: 'Monthly budget',
    blurb:
        'Set a budget, see how much is left, and get a heads-up before '
        'you go over.',
    xp: 60,
    icon: CupertinoIcons.chart_pie_fill,
    tint: SavvoColors.mint,
  ),
  UnlockInfo(
    unlock: Unlock.customCategories,
    title: 'Your own categories',
    blurb: 'Make categories that fit your life: rent, pets, chai, anything.',
    xp: 140,
    icon: CupertinoIcons.square_grid_2x2_fill,
    tint: SavvoColors.peach,
  ),
  UnlockInfo(
    unlock: Unlock.paydayMonth,
    title: 'Payday month',
    blurb:
        'Start your month on your salary day, so budgets and Insights '
        'follow your money.',
    xp: 200,
    icon: CupertinoIcons.calendar,
    tint: SavvoColors.skyTile,
  ),
  UnlockInfo(
    unlock: Unlock.insightsHistory,
    title: 'Insights history',
    blurb:
        'Switch between week, month and year, and look back at earlier '
        'periods.',
    xp: 260,
    icon: CupertinoIcons.chart_bar_alt_fill,
    tint: SavvoColors.lavender,
  ),
];

/// XP anyone can reach without waiting for a month to end: the tour, the
/// getting-started quests other than turning on SMS (phones without it) and
/// the Money Master badge.
const guaranteedXp = SettingsStore.tourReward + 4 * 20 + 50;

/// The catalogue entry for [u].
UnlockInfo unlockInfo(Unlock u) =>
    unlockCatalog.firstWhere((i) => i.unlock == u);

/// True when [u] is open for the user in [context] (and rebuilds on change).
bool isUnlocked(BuildContext context, Unlock u) =>
    SettingsScope.of(context).isUnlocked(u.name);

/// Unlocks the user has enough XP for but hasn't claimed yet.
List<UnlockInfo> readyUnlocks(BuildContext context) {
  final settings = SettingsScope.of(context);
  final xp = Progress.of(context).xp;
  return [
    for (final i in unlockCatalog)
      if (xp >= i.xp && !settings.isUnlocked(i.id)) i,
  ];
}
