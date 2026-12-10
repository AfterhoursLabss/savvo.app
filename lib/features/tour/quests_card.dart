import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/theme/theme.dart';
import '../../data/app_scope.dart';
import '../../data/category_store.dart';
import '../../data/models/transaction.dart';
import '../../data/settings_store.dart';
import '../../widgets/amount_dialog.dart';
import '../../widgets/pressable.dart';
import '../quick_add/quick_add_sheet.dart';
import '../sms/sms_sync.dart';

/// One getting-started quest. [done] is read from real app state, so it
/// ticks itself off when the user actually does the thing.
class Quest {
  /// Creates a quest.
  const Quest({
    required this.id,
    required this.title,
    required this.hint,
    required this.done,
    this.onTap,
    this.xp = 20,
  });

  /// Stable id.
  final String id;

  /// What to do.
  final String title;

  /// How, in a few words.
  final String hint;

  /// Whether it is done.
  final bool done;

  /// Starts the quest, when it can be started from Home.
  final VoidCallback? onTap;

  /// Points it is worth.
  final int xp;
}

/// The quests for the current state of the app.
List<Quest> buildQuests(BuildContext context) {
  final settings = SettingsScope.of(context);
  final store = AppScope.of(context);
  final categories = CategoryScope.of(context);
  final sms = SmsScope.of(context);
  return [
    Quest(
      id: 'income',
      title: 'Add your monthly income',
      hint: "See what's left after spending",
      done: settings.hasIncome,
      onTap: () => editMonthlyIncome(
        context,
        currentPaise: settings.monthlyIncomePaise,
        save: settings.setMonthlyIncome,
      ),
    ),
    if (sms.isSupported)
      Quest(
        id: 'sms',
        title: 'Turn on bank SMS',
        hint: 'Payments log themselves',
        done: settings.smsEnabled,
        onTap: sms.enable,
      ),
    Quest(
      id: 'add',
      title: 'Log a payment with +',
      hint: 'Try "50 chai"',
      done: store.transactions.any((t) => t.source == TransactionSource.manual),
      onTap: () => showQuickAddSheet(context),
    ),
    Quest(
      id: 'category',
      title: 'Fix a category once',
      hint: 'Savvo learns it for next time',
      done: categories.categorizer.rules.isNotEmpty,
    ),
    Quest(
      id: 'insights',
      title: 'Open Insights',
      hint: 'See where your money goes',
      done: settings.insightsVisited,
    ),
  ];
}

/// Home card with the getting-started quests: XP, a level bar, and a list
/// that ticks itself off. When every quest is done it shows the Level 2
/// badge and can be closed. Hidden after closing.
class QuestsCard extends StatelessWidget {
  /// Creates the card.
  const QuestsCard({super.key});

  /// Badge for finishing every quest.
  static const badge = 'Money Master';

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final quests = buildQuests(context);
    final total = quests.fold(0, (s, q) => s + q.xp);
    final xp = quests.where((q) => q.done).fold(0, (s, q) => s + q.xp);
    final allDone = xp == total;
    if (!questsCardVisible(settings, allDone: allDone)) {
      return const SizedBox.shrink();
    }
    if (allDone && !settings.badges.contains('money_master')) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => settings.earnBadge('money_master'),
      );
    }
    final secondary = CupertinoDynamicColor.resolve(
      SavvoColors.inkSecondary,
      context,
    );

    return Container(
      padding: const EdgeInsets.all(SavvoSpacing.md),
      decoration: BoxDecoration(
        color: CupertinoDynamicColor.resolve(SavvoColors.card, context),
        borderRadius: BorderRadius.circular(SavvoRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                CupertinoIcons.bolt_fill,
                size: 18,
                color: SavvoColors.nearBudget,
              ),
              const SizedBox(width: SavvoSpacing.xxs),
              Expanded(
                child: Text(
                  allDone ? 'All quests done' : 'Getting started',
                  style: SavvoText.bodyStrong.resolve(context),
                ),
              ),
              Text(
                '$xp / $total XP',
                style: SavvoText.caption
                    .copyWith(fontWeight: FontWeight.w700)
                    .resolve(context),
              ),
              // Quests are how XP (and so unlocks) is earned: the card can
              // only be closed once they're all done.
              if (allDone)
                CupertinoButton(
                  padding: const EdgeInsets.only(left: SavvoSpacing.xs),
                  minimumSize: const Size(32, 32),
                  onPressed: () => settings.setQuestsHidden(),
                  child: Semantics(
                    label: 'Close getting started',
                    child: Icon(
                      CupertinoIcons.xmark,
                      size: 16,
                      color: secondary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: SavvoSpacing.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(SavvoRadius.pill),
            child: SizedBox(
              height: 8,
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
                    tween: Tween(end: total == 0 ? 0 : xp / total),
                    duration: const Duration(milliseconds: 600),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: v,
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
          ),
          const SizedBox(height: SavvoSpacing.xs),
          if (allDone)
            Padding(
              padding: const EdgeInsets.only(top: SavvoSpacing.xs),
              child: Text(
                'Badge unlocked: $badge 🏆 You know Savvo inside out.',
                style: SavvoText.secondary.resolve(context),
              ),
            )
          else
            for (final q in quests) _QuestRow(quest: q),
        ],
      ),
    );
  }
}

class _QuestRow extends StatelessWidget {
  const _QuestRow({required this.quest});

  final Quest quest;

  @override
  Widget build(BuildContext context) {
    final accent = CupertinoDynamicColor.resolve(SavvoColors.deepMint, context);
    final q = quest;
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: SavvoSpacing.xs),
      child: Row(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, a) => ScaleTransition(
              scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack),
              child: child,
            ),
            child: Icon(
              q.done
                  ? CupertinoIcons.checkmark_circle_fill
                  : CupertinoIcons.circle,
              key: ValueKey(q.done),
              size: 22,
              color: q.done
                  ? accent
                  : CupertinoDynamicColor.resolve(SavvoColors.track, context),
            ),
          ),
          const SizedBox(width: SavvoSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  q.title,
                  style: SavvoText.body
                      .copyWith(
                        fontSize: 15,
                        decoration: q.done ? TextDecoration.lineThrough : null,
                        color: q.done ? SavvoColors.inkSecondary : null,
                      )
                      .resolve(context),
                ),
                Text(q.hint, style: SavvoText.caption.resolve(context)),
              ],
            ),
          ),
          Text(
            '+${q.xp} XP',
            style: SavvoText.caption
                .copyWith(
                  fontWeight: FontWeight.w700,
                  color: q.done ? accent : null,
                )
                .resolve(context),
          ),
        ],
      ),
    );
    if (q.done || q.onTap == null) {
      return Semantics(
        label: '${q.title}${q.done ? ', done' : ''}',
        excludeSemantics: true,
        child: row,
      );
    }
    return Pressable(
      onTap: () {
        HapticFeedback.lightImpact();
        q.onTap!();
      },
      child: Semantics(
        button: true,
        label: q.title,
        excludeSemantics: true,
        child: row,
      ),
    );
  }
}

/// True when the getting-started card shows: after the tour, until every
/// quest is done and the user closes it. Closing it earlier (before quests
/// earned XP for unlocks) no longer hides it while quests remain.
bool questsCardVisible(SettingsStore settings, {required bool allDone}) =>
    settings.tourDone && !(allDone && settings.questsHidden);

/// [QuestsCard] with the spacing it needs above it; nothing at all when the
/// card is hidden.
class QuestsSlot extends StatelessWidget {
  /// Creates the slot.
  const QuestsSlot({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    final visible = questsCardVisible(
      settings,
      allDone: buildQuests(context).every((q) => q.done),
    );
    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: visible
          ? const Padding(
              padding: EdgeInsets.only(top: SavvoSpacing.sm),
              child: QuestsCard(),
            )
          : const SizedBox(width: double.infinity),
    );
  }
}
