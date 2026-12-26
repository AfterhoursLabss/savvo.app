import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/format/date.dart';
import '../../core/theme/theme.dart';
import '../../data/settings_store.dart';
import '../../widgets/section_note.dart';
import '../sms/sms_sync.dart';
import 'reminders.dart';
import '../../widgets/ruled_section.dart';

/// Settings section for Savvo's own notifications: the "saved" confirmation,
/// and the evening reminder with its time.
///
/// A switch shows as on only when notifications really arrive, so both are
/// off while Android blocks them. Turning one on is what asks for permission.
class ReminderSettingsSection extends StatelessWidget {
  /// Creates the section.
  const ReminderSettingsSection({super.key});

  Future<void> _set(
    BuildContext context, {
    required bool on,
    required bool evenings,
  }) async {
    HapticFeedback.selectionClick();
    final reminders = ReminderScope.read(context);
    final done = evenings
        ? await reminders.setEveningReminder(on: on)
        : await reminders.setConfirmSaved(on: on);
    if (done || !context.mounted) return;
    if (await explainBlockedNotifications(context)) {
      await reminders.openSettingsFor(evenings: evenings);
    }
  }

  Future<void> _pickTime(BuildContext context) async {
    HapticFeedback.lightImpact();
    final settings = SettingsScope.read(context);
    final before = settings.eveningReminderMinutes;
    var minutes = before;
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (context) => Container(
        height: 280,
        color: CupertinoDynamicColor.resolve(SavvoColors.background, context),
        child: SafeArea(
          top: false,
          child: CupertinoDatePicker(
            mode: CupertinoDatePickerMode.time,
            initialDateTime: _at(before),
            onDateTimeChanged: (t) => minutes = t.hour * 60 + t.minute,
          ),
        ),
      ),
    );
    // Saved once, when the picker closes, so scrolling doesn't reschedule.
    if (minutes != before) await settings.setEveningReminderMinutes(minutes);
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
            onChanged: (on) => _set(context, on: on, evenings: false),
          ),
        ),
        CupertinoListTile(
          leading: const Icon(CupertinoIcons.moon),
          title: const Text('Evening reminder'),
          trailing: CupertinoSwitch(
            value: reminders.remindsEvenings,
            activeTrackColor: track,
            onChanged: (on) => _set(context, on: on, evenings: true),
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
        'A quiet note when payments are saved, and an evening reminder.',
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
Future<bool> explainBlockedNotifications(BuildContext context) async {
  final open = await showCupertinoDialog<bool>(
    context: context,
    builder: (context) => CupertinoAlertDialog(
      title: const Text('Allow notifications in Settings'),
      content: const Padding(
        padding: EdgeInsets.only(top: SavvoSpacing.xs),
        child: Text(
          'Android has notifications turned off for Savvo. Turn them on in '
          'the next screen, then come back.',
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
  return open ?? false;
}
