import 'package:flutter/cupertino.dart';

import '../../core/theme/theme.dart';
import '../app_usage/usage_settings_section.dart';
import '../notifications/notification_settings_section.dart';
import '../reminders/reminder_settings_section.dart';
import '../reminders/reminders.dart';
import '../sms/sms_settings_section.dart';
import 'privacy_note.dart';
import 'tracking_access.dart';

/// Opens the Permissions page on the current tab's stack.
void openPermissionsScreen(BuildContext context) {
  Navigator.of(context).push(
    CupertinoPageRoute<void>(
      title: 'Permissions',
      builder: (_) => const PermissionsScreen(),
    ),
  );
}

/// How many of the permissions this phone has are on. Subscribes to changes.
({int on, int total}) permissionCount(BuildContext context) {
  final reminders = ReminderScope.of(context);
  final states = [
    for (final a in TrackingAccess.values)
      if (a.isSupported(context)) a.isOn(context),
    if (reminders.isSupported) reminders.isAllowed,
  ];
  return (on: states.where((on) => on).length, total: states.length);
}

/// Everything the user can allow Savvo to use, in one place: what each one is
/// for, whether it's on, and where to change it.
class PermissionsScreen extends StatelessWidget {
  /// Creates the page.
  const PermissionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: SavvoColors.groupedBackground,
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Permissions'),
        previousPageTitle: 'Settings',
      ),
      child: SafeArea(
        child: ListView(
          children: const [
            SmsSettingsSection(),
            NotificationSettingsSection(),
            UsageSettingsSection(),
            ReminderAccessSection(),
            Padding(
              padding: EdgeInsets.all(SavvoSpacing.lg),
              child: PrivacyNote(),
            ),
          ],
        ),
      ),
    );
  }
}
