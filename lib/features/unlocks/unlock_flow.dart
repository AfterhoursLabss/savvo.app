import '../../core/analytics.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/theme/theme.dart';
import '../../data/settings_store.dart';
import '../../shell/shell_tabs.dart';
import '../../widgets/pressable.dart';
import '../../widgets/savvo_button.dart';
import '../categories/category_editor.dart';
import '../settings/money_editors.dart';
import '../tour/progress.dart';
import '../tour/quests_card.dart';
import 'unlock_celebration.dart';
import 'unlocks.dart';

/// Claims [info] (it must be ready), plays the celebration and, on "Try
/// it", opens the feature.
///
/// Works from the root navigator: the card or sheet that started it may be
/// gone by then (claiming makes the next unlock take its place).
Future<void> claimUnlock(BuildContext context, UnlockInfo info) async {
  HapticFeedback.mediumImpact();
  final nav = Navigator.of(context, rootNavigator: true);
  await SettingsScope.read(context).unlock(info.id);
  Analytics.log(AnalyticsEvent.unlockClaimed, label: info.id);
  if (!nav.mounted) return;
  final tryIt = await showUnlockCelebration(nav.context, info);
  if (tryIt && nav.mounted) await openUnlocked(nav.context, info.unlock);
}

/// Opens the feature [u] after unlocking it.
Future<void> openUnlocked(BuildContext context, Unlock u) async {
  switch (u) {
    case Unlock.budget:
      await editMonthlyBudget(context);
    case Unlock.customCategories:
      await showCategoryEditor(context);
    case Unlock.paydayMonth:
      await editMonthStartDay(context);
    case Unlock.insightsHistory:
      ShellTabs.show(ShellTabs.insights);
  }
}

/// Opens [u] when it's unlocked; otherwise shows how far off it is (or
/// lets the user claim it when they have the XP).
Future<void> whenUnlocked(
  BuildContext context,
  Unlock u,
  Future<void> Function() open,
) async {
  if (SettingsScope.read(context).isUnlocked(u.name)) return open();
  HapticFeedback.selectionClick();
  return showLockedSheet(context, u);
}

/// Sheet for a feature that's still locked: what it does, the XP it needs,
/// and ways to earn it. With enough XP it offers "Unlock now".
Future<void> showLockedSheet(BuildContext context, Unlock u) =>
    showCupertinoModalPopup<void>(
      context: context,
      builder: (_) => _LockedSheet(info: unlockInfo(u), host: context),
    );

class _LockedSheet extends StatelessWidget {
  const _LockedSheet({required this.info, required this.host});

  final UnlockInfo info;

  /// Context of the screen underneath, which outlives the sheet.
  final BuildContext host;

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final xp = Progress.of(context).xp;
    final ready = xp >= info.xp;
    final quests = [
      for (final q in buildQuests(context))
        if (!q.done) q,
    ];
    void close() => Navigator.of(context).pop();

    return Container(
      decoration: BoxDecoration(
        color: CupertinoDynamicColor.resolve(SavvoColors.background, context),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(SavvoRadius.sheet),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(SavvoSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              UnlockBadge(info: info, unlocked: false, size: 72),
              const SizedBox(height: SavvoSpacing.sm),
              Text(info.title, style: SavvoText.title.resolve(context)),
              const SizedBox(height: SavvoSpacing.xxs),
              Text(
                info.blurb,
                textAlign: TextAlign.center,
                style: SavvoText.secondary.resolve(context),
              ),
              const SizedBox(height: SavvoSpacing.md),
              XpBar(xp: xp, goal: info.xp),
              const SizedBox(height: SavvoSpacing.xxs),
              Text(
                ready
                    ? 'You have $xp XP: ready to unlock'
                    : 'Opens at ${info.xp} XP · ${info.xp - xp} XP to go',
                style: SavvoText.caption
                    .copyWith(fontWeight: FontWeight.w600)
                    .resolve(context),
              ),
              const SizedBox(height: SavvoSpacing.md),
              if (ready)
                SavvoButton(
                  label: 'Unlock now',
                  icon: CupertinoIcons.lock_open_fill,
                  onPressed: () {
                    close();
                    claimUnlock(host, info);
                  },
                )
              else ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Ways to earn XP',
                    style: SavvoText.sectionHeader.resolve(context),
                  ),
                ),
                if (!settings.tourDone || settings.tourXp == 0)
                  _EarnRow(
                    title: 'Take the tour',
                    xp: SettingsStore.tourReward,
                    onTap: () {
                      close();
                      settings.setTourDone(done: false);
                    },
                  ),
                for (final q in quests)
                  _EarnRow(
                    title: q.title,
                    xp: q.xp,
                    onTap: q.onTap == null
                        ? null
                        : () {
                            close();
                            q.onTap!();
                          },
                  ),
                if (quests.isEmpty && settings.tourXp > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: SavvoSpacing.xs),
                    child: Text(
                      'Keep a month within budget or save 20% of your income '
                      'to earn badges.',
                      style: SavvoText.caption.resolve(context),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EarnRow extends StatelessWidget {
  const _EarnRow({required this.title, required this.xp, this.onTap});

  final String title;
  final int xp;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: SavvoSpacing.xs),
      child: Row(
        children: [
          Icon(
            CupertinoIcons.bolt_fill,
            size: 16,
            color: CupertinoDynamicColor.resolve(SavvoColors.deepMint, context),
          ),
          const SizedBox(width: SavvoSpacing.xs),
          Expanded(child: Text(title, style: SavvoText.body.resolve(context))),
          Text(
            '+$xp XP',
            style: SavvoText.caption
                .copyWith(fontWeight: FontWeight.w700)
                .resolve(context),
          ),
        ],
      ),
    );
    if (onTap == null) return row;
    return Pressable(
      onTap: onTap,
      child: Semantics(button: true, label: '$title, plus $xp XP', child: row),
    );
  }
}

/// A feature's round badge: its colour and icon when unlocked, grey with a
/// small lock while locked.
class UnlockBadge extends StatelessWidget {
  /// Creates the badge.
  const UnlockBadge({
    super.key,
    required this.info,
    required this.unlocked,
    this.size = 40,
  });

  /// Which feature.
  final UnlockInfo info;

  /// Whether to show it unlocked.
  final bool unlocked;

  /// Diameter.
  final double size;

  @override
  Widget build(BuildContext context) {
    final muted = CupertinoDynamicColor.resolve(SavvoColors.track, context);
    final grey = CupertinoDynamicColor.resolve(
      SavvoColors.inkSecondary,
      context,
    );
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            decoration: BoxDecoration(
              color: unlocked ? info.tint : muted,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(
              info.icon,
              size: size * 0.48,
              color: unlocked ? SavvoColors.onTile : grey,
            ),
          ),
          if (!unlocked)
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                padding: EdgeInsets.all(size * 0.06),
                decoration: BoxDecoration(
                  color: CupertinoDynamicColor.resolve(
                    SavvoColors.background,
                    context,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  CupertinoIcons.lock_fill,
                  size: size * 0.28,
                  color: grey,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// XP bar towards [goal] (full when reached).
class XpBar extends StatelessWidget {
  /// Creates the bar.
  const XpBar({super.key, required this.xp, required this.goal});

  /// XP the user has.
  final int xp;

  /// XP needed.
  final int goal;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(SavvoRadius.pill),
      child: SizedBox(
        height: 10,
        child: Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(
                color: CupertinoDynamicColor.resolve(
                  SavvoColors.track,
                  context,
                ),
              ),
            ),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: goal == 0 ? 1 : xp / goal),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: v.clamp(0, 1),
                heightFactor: 1,
                child: ColoredBox(
                  color: CupertinoDynamicColor.resolve(
                    SavvoColors.deepMint,
                    context,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Every unlock with its state, for the progress sheet. Ready ones have an
/// "Unlock" button; [host] is the screen under the sheet.
class UnlocksList extends StatelessWidget {
  /// Creates the list.
  const UnlocksList({super.key, required this.host});

  /// Context that outlives the sheet (claiming closes it first).
  final BuildContext host;

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final xp = Progress.of(context).xp;
    return Column(
      children: [
        for (final i in unlockCatalog)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: SavvoSpacing.xs),
            child: Row(
              children: [
                UnlockBadge(info: i, unlocked: settings.isUnlocked(i.id)),
                const SizedBox(width: SavvoSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        i.title,
                        style: SavvoText.bodyStrong.resolve(context),
                      ),
                      Text(
                        settings.isUnlocked(i.id)
                            ? 'Unlocked'
                            : xp >= i.xp
                            ? 'Ready to unlock'
                            : 'Opens at ${i.xp} XP',
                        style: SavvoText.caption.resolve(context),
                      ),
                    ],
                  ),
                ),
                if (!settings.isUnlocked(i.id) && xp >= i.xp)
                  SavvoButton(
                    label: 'Unlock',
                    compact: true,
                    expand: false,
                    onPressed: () {
                      Navigator.of(context).pop();
                      claimUnlock(host, i);
                    },
                  )
                else if (settings.isUnlocked(i.id))
                  Icon(
                    CupertinoIcons.checkmark_circle_fill,
                    color: CupertinoDynamicColor.resolve(
                      SavvoColors.deepMint,
                      context,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Home card that appears when the user has XP for a feature they haven't
/// claimed: "Ready to unlock · Monthly budget" with an Unlock button.
class UnlockReadyCard extends StatelessWidget {
  /// Creates the card.
  const UnlockReadyCard({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final ready = settings.tourDone
        ? readyUnlocks(context)
        : const <UnlockInfo>[];
    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: ready.isEmpty
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: SavvoSpacing.sm),
              child: TweenAnimationBuilder<double>(
                key: ValueKey(ready.first.id),
                tween: Tween(begin: 0.85, end: 1),
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOutBack,
                builder: (context, s, child) =>
                    Transform.scale(scale: s, child: child),
                child: _ReadyCard(info: ready.first, more: ready.length - 1),
              ),
            ),
    );
  }
}

class _ReadyCard extends StatelessWidget {
  const _ReadyCard({required this.info, required this.more});

  final UnlockInfo info;
  final int more;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(SavvoSpacing.md),
      decoration: BoxDecoration(
        color: CupertinoDynamicColor.resolve(SavvoColors.card, context),
        borderRadius: BorderRadius.circular(SavvoRadius.card),
        border: Border.all(color: info.tint, width: 2),
      ),
      child: Row(
        children: [
          UnlockBadge(info: info, unlocked: false, size: 48),
          const SizedBox(width: SavvoSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  more > 0 ? 'Ready to unlock · $more more' : 'Ready to unlock',
                  style: SavvoText.caption
                      .copyWith(fontWeight: FontWeight.w700)
                      .resolve(context),
                ),
                Text(info.title, style: SavvoText.bodyStrong.resolve(context)),
              ],
            ),
          ),
          SavvoButton(
            label: 'Unlock',
            compact: true,
            expand: false,
            onPressed: () => claimUnlock(context, info),
          ),
        ],
      ),
    );
  }
}

/// "🔒 200 XP" for a locked feature's row (e.g. in Settings).
class LockedInfo extends StatelessWidget {
  /// Creates the label for [unlock].
  const LockedInfo(this.unlock, {super.key});

  /// Which feature.
  final Unlock unlock;

  @override
  Widget build(BuildContext context) {
    final grey = CupertinoDynamicColor.resolve(
      SavvoColors.inkSecondary,
      context,
    );
    return Semantics(
      label: 'Locked, opens at ${unlockInfo(unlock).xp} XP',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(CupertinoIcons.lock_fill, size: 14, color: grey),
          const SizedBox(width: 4),
          Text(
            '${unlockInfo(unlock).xp} XP',
            style: SavvoText.secondary.resolve(context),
          ),
        ],
      ),
    );
  }
}
