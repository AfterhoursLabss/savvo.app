import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/theme/theme.dart';
import '../../data/app_scope.dart';
import '../../widgets/toast.dart';
import 'banks_screen.dart';
import 'sms_importer.dart';
import 'sms_sync.dart';
import '../../widgets/dots_loader.dart';

/// Settings section to turn bank SMS reading on/off, scan now, and see the
/// banks detected. Hidden on iPhone (no SMS access there).
class SmsSettingsSection extends StatelessWidget {
  /// Creates the section.
  const SmsSettingsSection({super.key});

  Future<void> _turnOn(BuildContext context) async {
    final ok = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Log payments from bank SMS?'),
        content: const Padding(
          padding: EdgeInsets.only(top: SavvoSpacing.xs),
          child: Text(
            'Savvo reads only messages from banks (never personal chats), '
            'right here on your phone. Nothing is uploaded. It will add your '
            'last 6 months of payments now.',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Not now'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Allow'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await turnOnBankSms(context);
  }

  @override
  Widget build(BuildContext context) {
    final sync = SmsScope.of(context);
    if (!sync.isSupported) return const SizedBox.shrink();
    // Came back from system settings with permission: show what was added.
    final pending = sync.takePendingReport();
    if (pending != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) _report(context, pending);
      });
    }
    final banks = AppScope.of(context).smsBanks;

    return CupertinoListSection.insetGrouped(
      header: const Text('Bank SMS'),
      footer: const Text(
        'Only messages from banks are read, on this phone. Payments are logged '
        'automatically; anything unclear goes to Needs review.',
      ),
      children: [
        CupertinoListTile(
          leading: const Icon(CupertinoIcons.chat_bubble_text),
          title: const Text('Log payments from SMS'),
          trailing: CupertinoSwitch(
            value: sync.isEnabled,
            activeTrackColor: CupertinoDynamicColor.resolve(
              SavvoColors.deepMint,
              context,
            ),
            onChanged: (on) {
              HapticFeedback.selectionClick();
              on ? _turnOn(context) : sync.disable();
            },
          ),
        ),
        if (sync.isEnabled) ...[
          CupertinoListTile(
            leading: const Icon(CupertinoIcons.arrow_2_circlepath),
            title: const Text('Scan now'),
            trailing: sync.isBusy
                ? DotsLoader(
                    color: CupertinoDynamicColor.resolve(
                      SavvoColors.deepMint,
                      context,
                    ),
                  )
                : null,
            onTap: sync.isBusy
                ? null
                : () async {
                    final r = await sync.syncNow();
                    if (context.mounted) _report(context, r);
                  },
          ),
          CupertinoListTile(
            leading: const Icon(CupertinoIcons.building_2_fill),
            title: const Text('Banks detected'),
            additionalInfo: Text(
              banks.isEmpty ? 'None yet' : '${banks.length}',
            ),
            trailing: const CupertinoListTileChevron(),
            onTap: () => openBanksScreen(context),
          ),
        ],
      ],
    );
  }
}

/// Asks Android for SMS access and imports the last 6 months, saying what
/// was added. When Android refuses, explains how to allow it in Settings.
Future<void> turnOnBankSms(BuildContext context) async {
  final sync = SmsScope.read(context);
  final result = await sync.enable();
  if (!context.mounted) return;
  if (result == null && !sync.hasAccess) {
    await _explainBlocked(context, sync);
    return;
  }
  HapticFeedback.mediumImpact();
  _report(context, result);
}

/// Android didn't grant SMS. Either the user said no, or (common for apps
/// installed from a file) Android blocked the prompt as a "restricted
/// setting". Explain both and offer the App info page.
Future<void> _explainBlocked(BuildContext context, SmsSync sync) async {
  final open = await showCupertinoDialog<bool>(
    context: context,
    builder: (context) => CupertinoAlertDialog(
      title: const Text('Allow SMS in Settings'),
      content: const Padding(
        padding: EdgeInsets.only(top: SavvoSpacing.xs),
        child: Text(
          'Android didn\'t give Savvo SMS access. If Savvo was installed '
          'from a file, Android blocks it until you allow it:\n\n'
          '1. Tap Open settings\n'
          '2. Tap ⋮ (top right) → Allow restricted settings\n'
          '3. Permissions → SMS → Allow\n\n'
          'Then come back; Savvo finishes the rest.',
          textAlign: TextAlign.left,
        ),
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Not now'),
        ),
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Open settings'),
        ),
      ],
    ),
  );
  if (open == true) await sync.openSettingsToGrant();
}

void _report(BuildContext context, SmsImportResult? r) {
  if (r == null) return;
  final banks = r.banks.length;
  showToast(
    context,
    r.added.isEmpty
        ? 'All caught up. No new payments found.'
        : 'Added ${r.added.length} payment${r.added.length == 1 ? '' : 's'}'
              '${banks > 0 ? ' from $banks bank${banks == 1 ? '' : 's'}' : ''}',
  );
}
