import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../widgets/section_note.dart';
import '../permissions/tracking_access.dart';
import 'usage_watch.dart';
import '../../widgets/ruled_section.dart';
import '../../widgets/savvo_sheet.dart';

/// Asking about money sent with payment apps (Android only), on the
/// Permissions page: shows whether Usage access is on and opens the system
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
    final ok = await askSheet(
      context,
      title: 'Ask about money you send?',
      message:
          'Google Pay and PhonePe don\'t alert you about money you send. With '
          'Usage access, Savvo can ask you.',
      points: const [
        SheetPoint(
          'Sees when a payment app was open and, if nothing was logged, asks '
          'on Home whether you paid',
          icon: CupertinoIcons.arrow_up_right,
        ),
        SheetPoint(
          'Never sees what was on the screen',
          icon: CupertinoIcons.eye_slash,
        ),
        SheetPoint(
          'Stays on this phone. Nothing is uploaded',
          icon: CupertinoIcons.lock_shield,
        ),
      ],
      note: 'Turn Savvo on in the next screen.',
      yes: 'Open settings',
    );
    if (ok) await watch.openAccessSettings();
  }

  @override
  Widget build(BuildContext context) {
    final watch = UsageScope.of(context);
    if (!watch.isSupported) return const SizedBox.shrink();
    return RuledSection(
      footer: SectionNote(TrackingAccess.usage.benefit),
      children: [
        CupertinoListTile(
          leading: const Icon(CupertinoIcons.arrow_up_right),
          title: Text(TrackingAccess.usage.title),
          additionalInfo: Text(watch.hasAccess ? 'On' : 'Off'),
          trailing: const CupertinoListTileChevron(),
          onTap: () => _open(context, watch),
        ),
      ],
    );
  }
}
