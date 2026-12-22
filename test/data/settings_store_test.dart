import 'package:flutter_test/flutter_test.dart';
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
}
