import 'package:flutter/cupertino.dart';

import '../../core/theme/theme.dart';
import '../../widgets/pressable.dart';
import '../../widgets/savvo_sheet.dart';
import '../unlocks/unlock_flow.dart';
import '../unlocks/unlocks.dart';
import 'progress.dart';

/// "240 XP" in the sky at the top of Home, with a dot when an unlock is
/// ready. Tapping it opens [showProgressSheet].
class XpChip extends StatelessWidget {
  /// Creates the chip.
  const XpChip({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Progress.of(context);
    final ready = readyUnlocks(context).isNotEmpty;
    final ink = CupertinoDynamicColor.resolve(SavvoColors.onSky, context);
    return Pressable(
      onTap: () => showProgressSheet(context),
      child: Semantics(
        button: true,
        label:
            'Level ${p.level}, ${p.xp} XP${ready ? ', an unlock is ready' : ''}. '
            'Open progress',
        excludeSemantics: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: SavvoSpacing.minTapTarget,
            minHeight: SavvoSpacing.minTapTarget,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (ready) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: ink, shape: BoxShape.circle),
                ),
                const SizedBox(width: SavvoSpacing.xxs + 2),
              ],
              TweenAnimationBuilder<double>(
                tween: Tween(end: p.xp.toDouble()),
                duration: const Duration(milliseconds: 600),
                builder: (context, v, _) => Text(
                  '${v.round()} XP',
                  style: SavvoText.secondary.copyWith(
                    fontWeight: FontWeight.w600,
                    color: ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sheet with the level, an XP bar to the next level and every badge
/// (earned in colour, locked ones greyed with how to earn them).
Future<void> showProgressSheet(BuildContext context) =>
    showCupertinoModalPopup<void>(
      context: context,
      builder: (_) => _ProgressSheet(host: context),
    );

class _ProgressSheet extends StatelessWidget {
  const _ProgressSheet({required this.host});

  /// The screen underneath, which outlives the sheet.
  final BuildContext host;

  @override
  Widget build(BuildContext context) {
    final p = Progress.of(context);
    final next = p.nextLevelAt;
    return SavvoSheet(
      title: 'Level ${p.level} · ${p.levelName}',
      message: next == null
          ? '${p.xp} XP · top level reached'
          : '${p.xp} XP · ${next - p.xp} XP to Level ${p.level + 1}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          XpBar.of(p.levelProgress),
          const SizedBox(height: SavvoSpacing.lg),
          Text('Unlocks', style: SavvoText.sectionHeader.resolve(context)),
          const SizedBox(height: SavvoSpacing.xxs),
          UnlocksList(host: host),
          const SizedBox(height: SavvoSpacing.md),
          Text('Badges', style: SavvoText.sectionHeader.resolve(context)),
          const SizedBox(height: SavvoSpacing.xs),
          for (final b in badgeCatalog)
            _BadgeRow(badge: b, earned: p.earned.contains(b.id)),
          const SizedBox(height: SavvoSpacing.xs),
          Text(
            'XP comes from the tour, getting-started quests, badges and '
            'the first card you share each day. It opens features as it '
            'grows, is saved on this phone and never goes down.',
            style: SavvoText.caption.resolve(context),
          ),
        ],
      ),
    );
  }
}

class _BadgeRow extends StatelessWidget {
  const _BadgeRow({required this.badge, required this.earned});

  final BadgeInfo badge;
  final bool earned;

  @override
  Widget build(BuildContext context) {
    final muted = CupertinoDynamicColor.resolve(SavvoColors.track, context);
    return Semantics(
      label: '${badge.name}, ${earned ? 'earned' : 'locked: ${badge.how}'}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: SavvoSpacing.xs),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: earned ? SavvoColors.mint : muted,
                shape: BoxShape.circle,
              ),
              child: Icon(
                earned ? badge.icon : CupertinoIcons.lock_fill,
                size: 20,
                color: earned
                    ? SavvoColors.onTile
                    : CupertinoDynamicColor.resolve(
                        SavvoColors.inkSecondary,
                        context,
                      ),
              ),
            ),
            const SizedBox(width: SavvoSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    badge.name,
                    style: SavvoText.bodyStrong.resolve(context),
                  ),
                  Text(badge.how, style: SavvoText.caption.resolve(context)),
                ],
              ),
            ),
            if (badge.xp > 0)
              Text(
                earned ? '+${badge.xp} XP' : '${badge.xp} XP',
                style: SavvoText.caption
                    .copyWith(fontWeight: FontWeight.w700)
                    .resolve(context),
              ),
          ],
        ),
      ),
    );
  }
}
