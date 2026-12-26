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
        'card_shared',
      ]);
    });
  });

  test('sharing earns XP once a day', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await SettingsStore.load();
    final day = DateTime(2026, 12, 26, 9);
    expect(await s.earnShareXp(day), isTrue);
    expect(await s.earnShareXp(day.add(const Duration(hours: 5))), isFalse);
    expect(s.shareXp, SettingsStore.shareReward);
    expect(s.canEarnShareXp(day.add(const Duration(days: 1))), isTrue);
    await s.earnShareXp(day.add(const Duration(days: 1)));
    expect((await SettingsStore.load()).shareXp, 2 * SettingsStore.shareReward);
  });

  group('notifications', () {
    test('both on by default, at 9 pm, and choices are saved', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await SettingsStore.load();
      expect(s.confirmSaved, isTrue);
      expect(s.eveningReminder, isTrue);
      expect(s.eveningReminderMinutes, 21 * 60);

      await s.setConfirmSaved(on: false);
      await s.setEveningReminder(on: false);
      await s.setEveningReminderMinutes(20 * 60 + 30);
      final again = await SettingsStore.load();
      expect(again.confirmSaved, isFalse);
      expect(again.eveningReminder, isFalse);
      expect(again.eveningReminderMinutes, 20 * 60 + 30);
    });

    test(
      'recap notes: on, but not for who had turned the others off',
      () async {
        SharedPreferences.setMockInitialValues({});
        final s = await SettingsStore.load();
        expect(s.recapNotes, isTrue);
        // Turning the others off later leaves it alone.
        await s.setConfirmSaved(on: false);
        await s.setEveningReminder(on: false);
        expect((await SettingsStore.load()).recapNotes, isTrue);

        SharedPreferences.setMockInitialValues({
          'confirm_saved_payments': false,
          'evening_reminder': false,
        });
        final quiet = await SettingsStore.load();
        expect(quiet.recapNotes, isFalse);
        await quiet.setEveningReminder(on: true);
        expect((await SettingsStore.load()).recapNotes, isFalse);
      },
    );

    test('payments to confirm add up once each, then are taken', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await SettingsStore.load();
      await s.addPaymentsToConfirm(['a']);
      await s.addPaymentsToConfirm(['a', 'b']);
      expect(await s.takePaymentsToConfirm(), ['a', 'b']);
      expect(await s.takePaymentsToConfirm(), isEmpty);
    });

    test('a background save is noticed once', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await SettingsStore.load();
      expect(await s.takeSavedInBackground(), isFalse);
      await s.markSavedInBackground();
      expect(await s.takeSavedInBackground(), isTrue);
      expect(await s.takeSavedInBackground(), isFalse);
    });
  });
}
