import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Anonymous usage stats through Firebase Analytics: which screens and
/// features get used, so we know what to improve.
///
/// Privacy rules (see CLAUDE.md): events carry only names from [AnalyticsEvent]
/// and short labels, never SMS text, payees, amounts, account numbers or
/// anything typed. No advertising ID (removed in the Android manifest). Users
/// turn it off in Settings ([setEnabled]); debug builds never send.
///
/// Every call is safe without Firebase: in tests, or a build made without
/// `android/app/google-services.json`, [init] fails quietly and the rest do
/// nothing.
abstract final class Analytics {
  static FirebaseAnalytics? _fa;

  /// Starts Firebase. [enabled] is the user's Settings choice.
  static Future<void> init({required bool enabled}) async {
    try {
      await Firebase.initializeApp();
      _fa = FirebaseAnalytics.instance;
      await setEnabled(enabled);
    } on Object catch (e) {
      _fa = null;
      if (kDebugMode) debugPrint('Analytics off: $e');
    }
  }

  /// Turns sending on or off (always off in debug builds).
  static Future<void> setEnabled(bool on) async {
    try {
      await _fa?.setAnalyticsCollectionEnabled(on && !kDebugMode);
    } on Object catch (_) {}
  }

  /// Records that a main tab was opened ([tab] is "home", "activity"…).
  static void tab(String tab) =>
      _send(() => _fa!.logScreenView(screenName: tab, screenClass: 'tab'));

  /// Records [event], with an optional short [label] such as "excel" or a
  /// feature id. Never pass user data.
  static void log(AnalyticsEvent event, {String? label}) => _send(
    () => _fa!.logEvent(
      name: event.wireName,
      parameters: label == null ? null : {'label': label},
    ),
  );

  static void _send(Future<void> Function() call) {
    if (_fa == null) return;
    call().catchError((Object _) {});
  }
}

/// The only events Savvo records. [wireName] is what Firebase sees, so never
/// change one.
enum AnalyticsEvent {
  /// Finished onboarding.
  onboardingDone('onboarding_done'),

  /// Turned on reading bank SMS.
  smsOn('sms_on'),

  /// Added a payment by hand (Quick add).
  quickAdd('quick_add'),

  /// Claimed an XP unlock; label is the unlock id.
  unlockClaimed('unlock_claimed'),

  /// Exported a report; label is the format.
  exportDone('export_done'),

  /// Shared or saved a card; label is its kind (week, month, year, noticed).
  cardShared('card_shared');

  const AnalyticsEvent(this.wireName);

  /// The event name sent to Firebase.
  final String wireName;
}
