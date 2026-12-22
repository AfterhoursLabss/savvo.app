import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/core/analytics.dart';
import 'package:savvo/data/settings_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('balance watch (Missing amount cards)', () {
    test('turning SMS on starts it, once', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await SettingsStore.load();
      expect(s.balanceWatchSince, isNull);

      await s.setSmsEnabled(true);
      final first = s.balanceWatchSince;
      expect(first, isNotNull);

      await s.setSmsEnabled(false);
      await s.setSmsEnabled(true);
      expect(s.balanceWatchSince, first);
    });

    test('turning SMS off never starts it', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await SettingsStore.load();
      await s.setSmsEnabled(false);
      expect(s.balanceWatchSince, isNull);
    });
  });

  group('usage stats', () {
    test('on by default, and the choice is saved', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await SettingsStore.load();
      expect(s.usageStats, isTrue);

      await s.setUsageStats(on: false);
      expect(s.usageStats, isFalse);
      expect((await SettingsStore.load()).usageStats, isFalse);
    });

    test('analytics calls are safe without Firebase', () async {
      await Analytics.init(enabled: true);
      Analytics.tab('home');
      Analytics.log(AnalyticsEvent.exportDone, label: 'pdf');
      await Analytics.setEnabled(false);
    });

    test('event names never change', () {
      expect(AnalyticsEvent.values.map((e) => e.wireName), [
        'onboarding_done',
        'sms_on',
        'quick_add',
        'unlock_claimed',
        'export_done',
      ]);
    });
  });
}
