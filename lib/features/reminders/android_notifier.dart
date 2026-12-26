import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../core/theme/theme.dart';
import '../insights/report_period.dart';
import 'evening_reminder.dart';
import 'local_notifier.dart';
import 'recap_reminder.dart';
import 'saved_confirmation.dart';

/// Android notifications through `flutter_local_notifications`.
///
/// Alarms are inexact on purpose: a few minutes either way don't matter, and
/// exact ones need a permission Savvo doesn't ask for.
class AndroidNotifier implements LocalNotifier {
  final _plugin = FlutterLocalNotificationsPlugin();

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  /// Savvo's one-colour mark, `res/drawable/ic_stat_savvo.xml`.
  static const _icon = 'ic_stat_savvo';

  /// One slot: a newer confirmation takes the place of an unread one, so
  /// they never pile up.
  static const _savedId = 1;

  /// First of [eveningsAhead] ids, one per scheduled evening.
  static const _firstEveningId = 100;

  /// First of three ids, one for each [ReportPeriod].
  static const _firstRecapId = 200;

  // Channel ids are stored by Android with the user's choices: never change
  // one. Names and descriptions can change.
  //
  // Each kind is its own group: Android bundles an app's ungrouped notes, and
  // tapping the bundle opens Home instead of the payment or Quick add.
  static const _saved = NotificationDetails(
    android: AndroidNotificationDetails(
      'saved_payments',
      'Saved payments',
      channelDescription:
          'A quiet note a couple of minutes after a payment is saved.',
      groupKey: 'saved_payments',
      icon: _icon,
      color: SavvoColors.deepMint,
      importance: Importance.low, // no sound: it's only good to know
      priority: Priority.low,
      // Amounts stay hidden on a lock screen that hides private content.
      visibility: NotificationVisibility.private,
    ),
  );
  static const _evening = NotificationDetails(
    android: AndroidNotificationDetails(
      'daily_reminder',
      'Daily reminder',
      channelDescription: 'One evening question about small payments.',
      groupKey: 'daily_reminder',
      icon: _icon,
      color: SavvoColors.deepMint,
    ),
  );

  static const _recaps = NotificationDetails(
    android: AndroidNotificationDetails(
      'recaps',
      'Recaps',
      channelDescription: 'When a new week, month or year is there to see.',
      groupKey: 'recaps',
      icon: _icon,
      color: SavvoColors.deepMint,
    ),
  );

  @override
  bool get isSupported => true;

  @override
  Future<void> start(void Function(String payload) onTap) async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(_icon),
      ),
      onDidReceiveNotificationResponse: (r) => onTap(r.payload ?? ''),
    );
    // The tap that opened Savvo isn't sent to the callback above.
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      onTap(launch?.notificationResponse?.payload ?? '');
    }
  }

  @override
  Future<bool> isAllowed() async =>
      await _android?.areNotificationsEnabled() ?? false;

  @override
  Future<bool> requestPermission() async =>
      await _android?.requestNotificationsPermission() ?? false;

  @override
  Future<void> openSettings() async => _android?.openAppNotificationSettings();

  @override
  Future<void> showSaved(SavedConfirmation confirmation, String payload) =>
      _plugin.show(
        id: _savedId,
        title: confirmation.title,
        body: confirmation.body,
        notificationDetails: _saved,
        payload: payload,
      );

  @override
  Future<void> scheduleEvenings(List<DateTime> times, String payload) async {
    for (var i = 0; i < eveningsAhead; i++) {
      final id = _firstEveningId + i;
      if (i >= times.length) {
        await _plugin.cancel(id: id);
        continue;
      }
      await _plugin.zonedSchedule(
        id: id,
        title: eveningReminderTitle,
        body: eveningReminderBody,
        // The exact moment, so the zone it's written in doesn't matter and
        // no time zone database is needed.
        scheduledDate: tz.TZDateTime.from(times[i], tz.UTC),
        notificationDetails: _evening,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: payload,
      );
    }
  }

  @override
  Future<void> scheduleRecaps(List<RecapNotice> notices) async {
    for (final period in ReportPeriod.values) {
      final id = _firstRecapId + period.index;
      final notice = notices.where((n) => n.period == period).firstOrNull;
      if (notice == null) {
        await _plugin.cancel(id: id);
        continue;
      }
      await _plugin.zonedSchedule(
        id: id,
        title: notice.title,
        body: notice.body,
        scheduledDate: tz.TZDateTime.from(notice.at, tz.UTC),
        notificationDetails: _recaps,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: notice.payload,
      );
    }
  }
}
