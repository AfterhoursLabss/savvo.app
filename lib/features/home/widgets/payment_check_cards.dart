import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../../core/format/date.dart';
import '../../../core/theme/theme.dart';
import '../../../data/app_scope.dart';
import '../../../data/settings_store.dart';
import '../../../widgets/toast.dart';
import '../../app_usage/app_sessions.dart';
import '../../quick_add/quick_add_sheet.dart';
import 'action_pill.dart';
import 'home_block.dart';

/// The "Did you pay with Google Pay?" card on Home: payment apps were open
/// with no payment logged around them (see [findUnloggedSessions]),
/// usually money sent with Google Pay or PhonePe, which notify you about
/// nothing you send. One visit at a time, newest first, naming the app and
/// the time, with "1 of 3" when more are waiting; answering one fades it
/// out and brings in the next. Add opens Quick add at that time; No stops
/// asking about that visit (with Undo). Nothing is added without a tap.
///
/// Hidden when there are none.
class PaymentCheckCards extends StatelessWidget {
  /// Creates the card for [visits] (newest first).
  const PaymentCheckCards({super.key, required this.visits});

  /// Payment app visits to ask about, newest first.
  final List<AppSession> visits;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.06),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: visits.isEmpty
            ? const SizedBox(key: ValueKey('none'), width: double.infinity)
            : _VisitCard(
                key: ValueKey(visits.first.id),
                visit: visits.first,
                total: visits.length,
              ),
      ),
    );
  }
}

/// "at 2:32 PM", "yesterday at 9:10 PM", "on Mon, 16 Nov at 9:10 PM".
String visitTimeLabel(DateTime at, DateTime now) {
  final time = formatTime(at);
  return switch (formatDayLabel(at, now)) {
    'Today' => 'at $time',
    'Yesterday' => 'yesterday at $time',
    final day => 'on $day at $time',
  };
}

/// The time line: "2:32 PM", "Yesterday, 9:10 PM", "Mon, 16 Nov, 9:10 PM".
String visitChipLabel(DateTime at, DateTime now) {
  final time = formatTime(at);
  return switch (formatDayLabel(at, now)) {
    'Today' => time,
    final day => '$day, $time',
  };
}

class _VisitCard extends StatelessWidget {
  const _VisitCard({super.key, required this.visit, required this.total});

  final AppSession visit;

  /// Visits waiting, this one included.
  final int total;

  void _add(BuildContext context) {
    HapticFeedback.lightImpact();
    final now = AppScope.read(context).now;
    showQuickAddSheet(
      context,
      prefill: QuickAddPrefill(
        date: visit.end,
        hint:
            'You used ${visit.appName} ${visitTimeLabel(visit.end, now)}. '
            'How much, and what for?',
        app: visit.appName,
      ),
    );
  }

  void _no(BuildContext context) {
    HapticFeedback.lightImpact();
    final settings = SettingsScope.read(context);
    final now = AppScope.read(context).now;
    settings.dismissVisits([visit.id]);
    showToast(
      context,
      'Got it, no payment ${visitTimeLabel(visit.end, now)}',
      actionLabel: 'Undo',
      onAction: () => settings.undismissVisits([visit.id]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = AppScope.of(context).now;
    return HomeBlock(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Did you pay with ${visit.appName}?',
            style: SavvoText.title.resolve(context),
          ),
          const SizedBox(height: SavvoSpacing.xxs),
          Row(
            children: [
              Text(
                visitChipLabel(visit.end, now),
                style: SavvoText.secondary
                    .copyWith(
                      color: SavvoColors.ink,
                      fontWeight: FontWeight.w600,
                    )
                    .resolve(context),
              ),
              if (total > 1) ...[
                const Spacer(),
                Text('1 of $total', style: SavvoText.caption.resolve(context)),
              ],
            ],
          ),
          Text(
            'Nothing was logged around then.',
            style: SavvoText.secondary.resolve(context),
          ),
          const SizedBox(height: SavvoSpacing.sm),
          Wrap(
            spacing: SavvoSpacing.xs,
            runSpacing: SavvoSpacing.xs,
            children: [
              ActionPill(
                label: 'Add payment',
                fill: CupertinoDynamicColor.resolve(
                  SavvoColors.deepMint,
                  context,
                ),
                ink: CupertinoDynamicColor.resolve(
                  SavvoColors.onAccent,
                  context,
                ),
                onTap: () => _add(context),
              ),
              ActionPill(
                label: 'No',
                fill: SavvoColors.clear,
                ink: CupertinoDynamicColor.resolve(
                  SavvoColors.inkSecondary,
                  context,
                ),
                onTap: () => _no(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
