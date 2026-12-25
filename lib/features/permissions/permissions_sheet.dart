import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/theme/theme.dart';
import '../../data/app_scope.dart';
import '../../data/settings_store.dart';
import '../../widgets/savvo_button.dart';
import '../app_usage/usage_watch.dart';
import '../home/widgets/action_pill.dart';
import '../notifications/notification_sync.dart';
import '../sms/sms_settings_section.dart';
import '../sms/sms_sync.dart';
import 'privacy_note.dart';
import 'tracking_access.dart';

/// Shortest time between two showings of the sheet.
const permissionPromptGap = Duration(days: 1);

/// Shows the sheet listing what's still off, if anything is and it wasn't
/// shown within [permissionPromptGap].
Future<void> maybeShowPermissionsSheet(BuildContext context) async {
  final settings = SettingsScope.read(context);
  final now = AppScope.read(context).now;
  final last = settings.lastPermissionPrompt;
  if (last != null && now.difference(last) < permissionPromptGap) return;
  // Access can change in system settings while Savvo is closed.
  await (
    SmsScope.read(context).refreshAccess(),
    NotificationScope.read(context).refresh(),
    UsageScope.read(context).refresh(),
  ).wait;
  if (!context.mounted) return;
  final missing = [
    for (final a in TrackingAccess.values)
      if (a.isMissing(context)) a,
  ];
  if (missing.isEmpty) return;
  await settings.setLastPermissionPrompt(now);
  if (!context.mounted) return;
  await showCupertinoModalPopup<void>(
    context: context,
    builder: (_) => PermissionsSheet(items: missing),
  );
}

/// Explains each access that's off: what it does, how it improves tracking
/// and that everything stays on the phone, with a button to turn it on.
/// Rows turn into "On" as access is given; the sheet never insists.
class PermissionsSheet extends StatelessWidget {
  /// Creates the sheet for [items].
  const PermissionsSheet({super.key, required this.items});

  /// What was off when the sheet opened.
  final List<TrackingAccess> items;

  Future<void> _turnOn(BuildContext context, TrackingAccess access) async {
    HapticFeedback.lightImpact();
    switch (access) {
      case TrackingAccess.sms:
        await turnOnBankSms(context);
      case TrackingAccess.alerts:
        await NotificationScope.read(context).openAccessSettings();
      case TrackingAccess.usage:
        await UsageScope.read(context).openAccessSettings();
    }
  }

  @override
  Widget build(BuildContext context) {
    showPendingSmsReport(context);
    final allOn = !items.any((a) => a.isMissing(context));
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      decoration: BoxDecoration(
        color: CupertinoDynamicColor.resolve(SavvoColors.background, context),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(SavvoRadius.sheet),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            SavvoSpacing.lg,
            SavvoSpacing.xl,
            SavvoSpacing.lg,
            SavvoSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Scrolls on small phones and with large text; the button
              // below stays in reach.
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        allOn
                            ? 'You\'re all set'
                            : 'Help Savvo catch every payment',
                        style: SavvoText.title.resolve(context),
                      ),
                      const SizedBox(height: SavvoSpacing.xxs),
                      Text(
                        allOn
                            ? 'Savvo will take it from here.'
                            : 'Some payments may be missed until these are on.',
                        style: SavvoText.secondary.resolve(context),
                      ),
                      const SizedBox(height: SavvoSpacing.lg),
                      for (final a in items)
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: SavvoSpacing.lg,
                          ),
                          child: _AccessRow(
                            access: a,
                            on: !a.isMissing(context),
                            onTurnOn: () => _turnOn(context, a),
                          ),
                        ),
                      const PrivacyNote(),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: SavvoSpacing.md),
              SavvoButton(
                label: allOn ? 'Done' : 'Not now',
                style: allOn
                    ? SavvoButtonStyle.primary
                    : SavvoButtonStyle.tinted,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccessRow extends StatelessWidget {
  const _AccessRow({
    required this.access,
    required this.on,
    required this.onTurnOn,
  });

  final TrackingAccess access;
  final bool on;
  final VoidCallback onTurnOn;

  @override
  Widget build(BuildContext context) {
    final accent = CupertinoDynamicColor.resolve(SavvoColors.deepMint, context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: SavvoSize.badge,
          height: SavvoSize.badge,
          decoration: const BoxDecoration(
            color: SavvoColors.mint,
            shape: BoxShape.circle,
          ),
          child: Icon(
            access.icon,
            size: SavvoSize.badgeIcon,
            color: SavvoColors.onTile,
          ),
        ),
        const SizedBox(width: SavvoSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                access.title,
                style: SavvoText.body
                    .copyWith(fontWeight: FontWeight.w600)
                    .resolve(context),
              ),
              const SizedBox(height: SavvoSpacing.xxs),
              Text(access.benefit, style: SavvoText.caption.resolve(context)),
              const SizedBox(height: SavvoSpacing.xs),
              if (on)
                Row(
                  children: [
                    Icon(
                      CupertinoIcons.checkmark_circle_fill,
                      size: SavvoSize.badgeIcon,
                      color: accent,
                    ),
                    const SizedBox(width: SavvoSpacing.xxs),
                    Text(
                      'On',
                      style: SavvoText.caption
                          .copyWith(color: accent, fontWeight: FontWeight.w600)
                          .resolve(context),
                    ),
                  ],
                )
              else
                Semantics(
                  label: 'Turn on ${access.title}',
                  child: ActionPill(
                    label: 'Turn on',
                    fill: accent,
                    ink: CupertinoDynamicColor.resolve(
                      SavvoColors.onAccent,
                      context,
                    ),
                    onTap: onTurnOn,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
