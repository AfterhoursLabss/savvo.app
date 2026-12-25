import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/theme/theme.dart';
import '../../widgets/section_note.dart';
import '../permissions/tracking_access.dart';
import 'notification_sync.dart';
import 'payment_apps.dart';

/// Reading payment app notifications (Android only), on the Permissions
/// page: shows whether Notification access is on and opens the system screen
/// to change it.
class NotificationSettingsSection extends StatelessWidget {
  /// Creates the section.
  const NotificationSettingsSection({super.key});

  Future<void> _open(BuildContext context, NotificationSync sync) async {
    HapticFeedback.lightImpact();
    if (sync.hasAccess) {
      await sync.openAccessSettings();
      return;
    }
    final ok = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Catch payments without an SMS?'),
        content: Padding(
          padding: const EdgeInsets.only(top: SavvoSpacing.xs),
          child: Text(
            'Banks skip SMS for small UPI payments. Savvo can log them from '
            'UPI and bank app alerts (Google Pay, PhonePe, Paytm…) instead. '
            'Only these apps are read, on this phone: '
            '${paymentAppNames()}. Nothing is uploaded.\n\n'
            'Turn Savvo on in the next screen. If Android says it\'s a '
            'restricted setting, allow it from Savvo\'s App info (⋮ menu).',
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
    if (ok == true) await sync.openAccessSettings();
  }

  @override
  Widget build(BuildContext context) {
    final sync = NotificationScope.of(context);
    if (!sync.isSupported) return const SizedBox.shrink();
    return CupertinoListSection.insetGrouped(
      footer: SectionNote(TrackingAccess.alerts.benefit),
      children: [
        CupertinoListTile(
          leading: const Icon(CupertinoIcons.bell),
          title: Text(TrackingAccess.alerts.title),
          additionalInfo: Text(sync.hasAccess ? 'On' : 'Off'),
          trailing: const CupertinoListTileChevron(),
          onTap: () => _open(context, sync),
        ),
      ],
    );
  }
}
