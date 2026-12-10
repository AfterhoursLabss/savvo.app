import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/settings_store.dart';
import 'package:savvo/features/unlocks/unlocks.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('everyone can reach every unlock in their first sessions', () {
    expect(guaranteedXp, 270);
    final milestones = [for (final u in unlockCatalog) u.xp];
    expect(milestones, orderedEquals([...milestones]..sort()));
    expect(milestones.last, lessThanOrEqualTo(guaranteedXp));
    expect(unlockCatalog.map((u) => u.unlock), Unlock.values);
  });

  test('the payday id matches the store', () {
    expect(Unlock.paydayMonth.name, SettingsStore.paydayUnlock);
  });

  test('claiming is saved once', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await SettingsStore.load();
    expect(s.isUnlocked('budget'), isFalse);
    await s.unlock('budget');
    await s.unlock('budget');
    expect(s.unlocked, {'budget'});
  });

  test('months start on the 1st until Payday month is unlocked', () async {
    SharedPreferences.setMockInitialValues({'month_start_day': 25});
    final s = await SettingsStore.load();
    expect(s.monthStartDay, 1);
    expect(s.savedMonthStartDay, 25);
    await s.unlock(SettingsStore.paydayUnlock);
    expect(s.monthStartDay, 25);
  });

  group('people who update keep what they set up', () {
    test('budget, payday and own categories stay unlocked', () async {
      SharedPreferences.setMockInitialValues({
        'onboarding_done': true,
        'monthly_budget_paise': 2000000,
        'month_start_day': 25,
      });
      final s = await SettingsStore.load();
      await s.grandfatherUnlocks(hasCustomCategories: true);
      expect(s.unlocked, {'budget', 'paydayMonth', 'customCategories'});
    });

    test(
      'nothing set up: nothing given, Insights history still earned',
      () async {
        SharedPreferences.setMockInitialValues({'onboarding_done': true});
        final s = await SettingsStore.load();
        await s.grandfatherUnlocks(hasCustomCategories: false);
        expect(s.unlocked, isEmpty);
      },
    );

    test('a new install starts locked, and it only runs once', () async {
      SharedPreferences.setMockInitialValues({});
      final s = await SettingsStore.load();
      await s.grandfatherUnlocks(hasCustomCategories: false);
      await s.setOnboardingDone();
      await s.setMonthlyBudget(1500000);
      await s.grandfatherUnlocks(hasCustomCategories: false);
      expect(s.unlocked, isEmpty);
    });
  });
}
