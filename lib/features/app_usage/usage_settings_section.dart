import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/theme/theme.dart';
import 'usage_watch.dart';

/// Settings section for asking about money sent with payment apps
/// (Android only): shows whether Usage access is on and opens the system
/// screen to change it.
class UsageSettingsSection extends StatelessWidget {
  /// Creates the section.
  const UsageSettingsSection({super.key});

  Future<void> _open(BuildContext context, UsageWatch watch) async {
    HapticFeedback.lightImpact();
    if (watch.hasAccess) {
      await watch.openAccessSettings();
      return;
    }
    final ok = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Ask about money you send?'),
        content: const Padding(
          padding: EdgeInsets.only(top: SavvoSpacing.xs),
          child: Text(
            "Google Pay and PhonePe don't alert you about money you send. "
            'With Usage access, Nazar sees when a payment app was open and, '
            'if nothing was logged, asks on Home whether you paid. It never '
            'sees the screen, and nothing is uploaded.\n\n'
            'Turn Nazar on in the next screen.',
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
    if (ok == true) await watch.openAccessSettings();
  }

  @override
  Widget build(BuildContext context) {
    final watch = UsageScope.of(context);
    if (!watch.isSupported) return const SizedBox.shrink();
    return CupertinoListSection.insetGrouped(
      header: const Text('Money you send'),
      footer: const Text(
        'Payment apps send no alert for money you send. Nazar asks on Home '
        'when one was open and nothing was logged. Only when, never what '
        'was on screen.',
      ),
      children: [
        CupertinoListTile(
          leading: const Icon(CupertinoIcons.arrow_up_right),
          title: const Text('Ask after payment app use'),
          additionalInfo: Text(watch.hasAccess ? 'On' : 'Off'),
          trailing: const CupertinoListTileChevron(),
          onTap: () => _open(context, watch),
        ),
      ],
    );
  }
}
