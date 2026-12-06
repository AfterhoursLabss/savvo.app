import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/core/format/currency.dart';

void main() {
  group('formatRupees', () {
    test('small amounts have no grouping', () {
      expect(formatRupees(0), '₹0');
      expect(formatRupees(25000), '₹250');
      expect(formatRupees(99900), '₹999');
    });

    test('uses Indian lakh/crore grouping', () {
      expect(formatRupees(100000), '₹1,000');
      expect(formatRupees(12500000), '₹1,25,000');
      expect(formatRupees(1234567800), '₹1,23,45,678');
    });

    test('shows paise only when non-zero or forced', () {
      expect(formatRupees(12345), '₹123.45');
      expect(formatRupees(12305), '₹123.05');
      expect(formatRupees(12300, showPaise: true), '₹123.00');
    });

    test('negative amounts put the sign before the symbol', () {
      expect(formatRupees(-80000), '-₹800');
    });
  });
}
