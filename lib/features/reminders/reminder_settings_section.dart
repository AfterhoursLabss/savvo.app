import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/format/date.dart';
import '../../core/theme/theme.dart';
import '../../data/settings_store.dart';
import '../../widgets/section_note.dart';
import '../sms/sms_sync.dart';
import 'reminders.dart';
import '../../widgets/ruled_section.dart';
import '../../widgets/savvo_sheet.dart';

/// Settings section for Savvo's own notifications: the "saved" confirmation,
/// the evening reminder with its time, and new recaps.
///
/// A switch shows as on only when notifications really arrive, so all are
/// off while Android blocks them. Turning one on is what asks for permission.
class ReminderSettingsSection extends StatelessWidget {
  /// Creates the section.
  const ReminderSettingsSection({super.key});

  Future<void> _set(
    BuildContext context,
    ReminderKind kind, {
    required bool on,
  }) async {
    HapticFeedback.selectionClick();
    final reminders = ReminderScope.read(context);
    if (await reminders.turn(kind, on: on) || !context.mounted) return;
    if (await explainBlockedNotifications(context)) {
      await reminders.openSettingsFor(kind);
    }
  }

  Future<void> _pickTime(BuildContext context) async {
    HapticFeedback.lightImpact();
    final settings = SettingsScope.read(context);
    final picked = await showWheelSheet<int>(
      context,
      title: 'Reminder time',
      message: 'Android may show it a little later.',
      initial: settings.eveningReminderMinutes,
      action: 'Save',
      wheel: (context, onChanged) => SizedBox(
        height: sheetWheelHeight,
        child: CupertinoDatePicker(
          mode: CupertinoDatePickerMode.time,
          selectionOverlayBuilder: WheelRules.column,
          initialDateTime: _at(settings.eveningReminderMinutes),
          onDateTimeChanged: (t) => onChanged(t.hour * 60 + t.minute),
        ),
      ),
    );
    if (picked != null) await settings.setEveningReminderMinutes(picked);
  }

  static DateTime _at(int minutes) =>
      DateTime(2026, 1, 1, minutes ~/ 60, minutes % 60);

  @override
  Widget build(BuildContext context) {
    final reminders = ReminderScope.of(context);
    if (!reminders.isSupported) return const SizedBox.shrink();
    final settings = SettingsScope.of(context);
    final track = CupertinoDynamicColor.resolve(SavvoColors.deepMint, context);
    return RuledSection(
      header: const Text('Notifications'),
      children: [
        CupertinoListTile(
          leading: const Icon(CupertinoIcons.checkmark_circle),
          title: const Text('Confirm saved payments'),
          subtitle: SmsScope.of(context).hasAccess
              ? null
              : const Text('Starts once bank SMS is on'),
          trailing: CupertinoSwitch(
            value: reminders.confirmsSaved,
            activeTrackColor: track,
            onChanged: (on) => _set(context, ReminderKind.saved, on: on),
          ),
        ),
        CupertinoListTile(
          leading: const Icon(CupertinoIcons.moon),
          title: const Text('Evening reminder'),
          trailing: CupertinoSwitch(
            value: reminders.remindsEvenings,
            activeTrackColor: track,
            onChanged: (on) => _set(context, ReminderKind.evening, on: on),
          ),
        ),
        if (reminders.remindsEvenings)
          CupertinoListTile(
            leading: const Icon(CupertinoIcons.clock),
            title: const Text('Reminder time'),
            additionalInfo: Text(
              formatTime(_at(settings.eveningReminderMinutes)),
            ),
            trailing: const CupertinoListTileChevron(),
            onTap: () => _pickTime(context),
          ),
        CupertinoListTile(
          leading: const Icon(CupertinoIcons.rectangle_stack),
          title: const Text('New recaps'),
          trailing: CupertinoSwitch(
            value: reminders.mentionsRecaps,
            activeTrackColor: track,
            onChanged: (on) => _set(context, ReminderKind.recaps, on: on),
          ),
        ),
      ],
    );
  }
}

/// Whether Savvo may show notifications, on the Permissions page. Tapping it
/// asks for permission, or opens Android's settings once it's on.
class ReminderAccessSection extends StatelessWidget {
  /// Creates the section.
  const ReminderAccessSection({super.key});

  Future<void> _open(BuildContext context) async {
    HapticFeedback.lightImpact();
    final reminders = ReminderScope.read(context);
    if (!reminders.isAllowed) {
      if (await reminders.askPermission() || !context.mounted) return;
      if (!await explainBlockedNotifications(context)) return;
    }
    await reminders.openSettings();
  }

  @override
  Widget build(BuildContext context) {
    final reminders = ReminderScope.of(context);
    if (!reminders.isSupported) return const SizedBox.shrink();
    return RuledSection(
      footer: const SectionNote(
        'When payments are saved, an evening reminder, and new recaps.',
      ),
      children: [
        CupertinoListTile(
          leading: const Icon(CupertinoIcons.app_badge),
          title: const Text('Notifications'),
          additionalInfo: Text(reminders.isAllowed ? 'On' : 'Off'),
          trailing: const CupertinoListTileChevron(),
          onTap: () => _open(context),
        ),
      ],
    );
  }
}

/// Android won't show Savvo's prompt any more: says where to allow
/// notifications. True when the user wants to go there now.
Future<bool> explainBlockedNotifications(BuildContext context) => askSheet(
  context,
  title: 'Allow notifications in Settings',
  message:
      'Android has notifications turned off for Savvo. Turn them on in the '
      'next screen, then come back.',
  yes: 'Open settings',
);
