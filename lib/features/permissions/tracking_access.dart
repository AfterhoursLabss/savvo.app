import 'package:flutter/cupertino.dart';

import '../app_usage/usage_watch.dart';
import '../notifications/notification_sync.dart';
import '../sms/sms_sync.dart';

/// Something the user can allow so Savvo catches more payments.
enum TrackingAccess {
  /// Reading bank SMS.
  sms(
    icon: CupertinoIcons.chat_bubble_text,
    title: 'Bank SMS',
    benefit:
        'Logs UPI, card and bank payments for you as the bank texts. Reads '
        'only messages from banks, never personal chats.',
  ),

  /// Notification access, for payment app alerts.
  alerts(
    icon: CupertinoIcons.bell,
    title: 'Payment app alerts',
    benefit:
        'Catches small payments banks don\'t text about, like a ₹20 chai. '
        'Reads only UPI and bank apps.',
  ),

  /// Usage access, to ask about payments that leave no message.
  usage(
    icon: CupertinoIcons.arrow_up_right,
    title: 'Money you send',
    benefit:
        'Asks if you paid after you use Google Pay or PhonePe and nothing '
        'was logged. Sees only when the app was open, never the screen.',
  );

  const TrackingAccess({
    required this.icon,
    required this.title,
    required this.benefit,
  });

  /// Its icon, outlined like the ones in Settings.
  final IconData icon;

  /// What it is, in the user's words.
  final String title;

  /// What it does for them, and where it stops.
  final String benefit;

  /// Whether this phone has it. Subscribes to changes.
  bool isSupported(BuildContext context) => switch (this) {
    sms => SmsScope.of(context).isSupported,
    alerts => NotificationScope.of(context).isSupported,
    usage => UsageScope.of(context).isSupported,
  };

  /// Whether it's on. Subscribes to changes.
  bool isOn(BuildContext context) => switch (this) {
    sms => SmsScope.of(context).hasAccess,
    alerts => NotificationScope.of(context).hasAccess,
    usage => UsageScope.of(context).hasAccess,
  };

  /// Whether this phone has it and it's still off. Subscribes to changes.
  bool isMissing(BuildContext context) =>
      isSupported(context) && !isOn(context);
}
