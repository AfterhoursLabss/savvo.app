import 'package:flutter/cupertino.dart';

import '../../data/app_scope.dart';
import '../../data/settings_store.dart';
import '../../data/transaction_store.dart';
import 'quests_card.dart';

/// A badge someone can earn.
class BadgeInfo {
  /// Creates a badge.
  const BadgeInfo({
    required this.id,
    required this.name,
    required this.how,
    required this.icon,
    this.xp = 50,
  });

  /// Stable id (stored in settings).
  final String id;

  /// Display name.
  final String name;

  /// How to earn it.
  final String how;

  /// Its icon.
  final IconData icon;

  /// XP it is worth.
  final int xp;
}

/// Every badge, in display order.
const badgeCatalog = [
  BadgeInfo(
    id: 'sharp_eye',
    name: 'Sharp Eye',
    how: 'Finish the product tour',
    icon: CupertinoIcons.eye_fill,
    xp: 0, // the tour's own XP covers it
  ),
  BadgeInfo(
    id: 'money_master',
    name: 'Money Master',
    how: 'Finish every getting-started quest',
    icon: CupertinoIcons.rosette,
  ),
  BadgeInfo(
    id: 'budget_keeper',
    name: 'Budget Keeper',
    how: 'End a month within your budget',
    icon: CupertinoIcons.checkmark_shield_fill,
  ),
  BadgeInfo(
    id: 'saver',
    name: 'Saver',
    how: 'Keep 20% of your income in a month',
    icon: CupertinoIcons.money_dollar_circle_fill,
  ),
];

/// XP needed to reach each level (index 0 = level 1).
const levelThresholds = [0, 100, 250, 450, 700, 1000];

/// Names for each level.
const levelNames = ['Newbie', 'Tracker', 'Planner', 'Saver', 'Pro', 'Master'];

/// The user's XP, level and badges, worked out from saved progress and what
/// they have done. XP never goes down: tour XP, sharing and badges are saved,
/// quest XP comes from things that stay done.
class Progress {
  Progress._(this.xp, this.earned);

  /// Builds progress for the current app state.
  factory Progress.of(BuildContext context) {
    final settings = SettingsScope.of(context);
    final store = AppScope.of(context);
    final quests = buildQuests(context);
    final earned = {
      ...settings.badges,
      ..._derivedBadges(store, settings),
      if (quests.every((q) => q.done)) 'money_master',
    };
    final questXp = quests.where((q) => q.done).fold(0, (s, q) => s + q.xp);
    final badgeXp = badgeCatalog
        .where((b) => earned.contains(b.id))
        .fold(0, (s, b) => s + b.xp);
    return Progress._(
      settings.tourXp + questXp + badgeXp + settings.shareXp,
      earned,
    );
  }

  /// Total XP.
  final int xp;

  /// Ids of badges earned.
  final Set<String> earned;

  /// Current level, from 1.
  int get level {
    var l = 1;
    for (var i = 0; i < levelThresholds.length; i++) {
      if (xp >= levelThresholds[i]) l = i + 1;
    }
    return l;
  }

  /// Name of the current level.
  String get levelName => levelNames[level - 1];

  /// XP where the current level started.
  int get levelStart => levelThresholds[level - 1];

  /// XP needed for the next level, or null at the top.
  int? get nextLevelAt =>
      level < levelThresholds.length ? levelThresholds[level] : null;

  /// 0–1 progress through the current level.
  double get levelProgress {
    final next = nextLevelAt;
    if (next == null) return 1;
    return (xp - levelStart) / (next - levelStart);
  }

  /// Badges earned from past months: within budget, or 20% of income kept.
  /// Looks at the last 6 finished cycles that had spending.
  static Set<String> _derivedBadges(
    TransactionStore store,
    SettingsStore settings,
  ) {
    final cycle = settings.cycle;
    final out = <String>{};
    for (var i = 1; i <= 6; i++) {
      final from = cycle.shift(store.now, -i);
      final to = cycle.endOf(from);
      final spent = store.spentBetween(from, to);
      if (spent == 0) continue;
      if (settings.isUnlocked('budget') &&
          spent <= settings.monthlyBudgetPaise) {
        out.add('budget_keeper');
      }
      if (settings.hasIncome && spent <= settings.monthlyIncomePaise * 0.8) {
        out.add('saver');
      }
    }
    return out;
  }
}
