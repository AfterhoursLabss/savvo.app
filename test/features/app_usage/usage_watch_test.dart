import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/features/app_usage/usage_watch.dart';

import '../../helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('reads sessions only once access is given', () async {
    final source = FakeUsageSource()
      ..open(
        'com.phonepe.app',
        DateTime(2026, 11, 20, 10),
        DateTime(2026, 11, 20, 10, 2),
      );
    final watch = UsageWatch(source: source, clock: () => testNow);
    var changes = 0;
    watch.addListener(() => changes++);

    await watch.start();
    expect(watch.hasAccess, isFalse);
    expect(watch.sessions, isEmpty);

    source.access = true;
    await watch.refresh();
    expect(watch.hasAccess, isTrue);
    expect(watch.sessions.single.appName, 'PhonePe');
    expect(changes, 1);

    await watch.refresh();
    expect(changes, 1, reason: 'nothing changed, no rebuild');
    watch.dispose();
  });

  test('opens Usage access', () async {
    final source = FakeUsageSource();
    await UsageWatch(source: source).openAccessSettings();
    expect(source.settingsOpened, 1);
  });
}
