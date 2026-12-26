import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../widgets/section_note.dart';
import '../permissions/tracking_access.dart';
import 'notification_sync.dart';
import 'payment_apps.dart';
import '../../widgets/ruled_section.dart';
import '../../widgets/savvo_sheet.dart';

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
    final ok = await askSheet(
      context,
      title: 'Catch payments without an SMS?',
      points: [
        const SheetPoint(
          'Logs the small UPI payments banks don\'t text about, from payment '
          'app alerts',
          icon: CupertinoIcons.bell,
        ),
        SheetPoint(
          'Reads only ${paymentAppNames()}',
          icon: CupertinoIcons.app_badge,
        ),
        const SheetPoint(
          'Stays on this phone. Nothing is uploaded',
          icon: CupertinoIcons.lock_shield,
        ),
      ],
      note: 'Turn Savvo on in the next screen.',
      yes: 'Open settings',
    );
    if (ok) await sync.openAccessSettings();
  }

  @override
  Widget build(BuildContext context) {
    final sync = NotificationScope.of(context);
    if (!sync.isSupported) return const SizedBox.shrink();
    return RuledSection(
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
