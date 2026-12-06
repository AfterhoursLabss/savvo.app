import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/features/notifications/payment_apps.dart';

void main() {
  test('Settings names every app whose alerts are read', () {
    final names = paymentAppNames();
    for (final app in paymentApps.values) {
      expect(names, contains(app.name));
    }
    expect(names, endsWith(' and IDFC FIRST'));
  });
}
