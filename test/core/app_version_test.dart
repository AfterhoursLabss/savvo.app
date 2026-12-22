import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/core/app_version.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('formats the platform version as "name (build)"', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.oxvishall.savvo/app_info'),
          (call) async => {'name': '0.1.1', 'build': '2'},
        );
    expect(await AppVersion.load(), '0.1.1 (2)');
  });

  test('format handles a missing build or name', () {
    expect(AppVersion.format(name: '1.0.0', build: ''), '1.0.0');
    expect(AppVersion.format(name: '', build: '3'), isNull);
    expect(AppVersion.format(), isNull);
  });
}
