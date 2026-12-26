import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/transaction_store.dart';
import 'package:savvo/widgets/skyline.dart';

void main() {
  DaySpend day(int d, int paise) =>
      DaySpend(DateTime(2026, 11, d), paise, payments: paise == 0 ? 0 : 1);
  final now = DateTime(2026, 11, 7, 9);

  test('the brand skyline is the month once it looks like a city', () {
    final thin = [for (var d = 1; d <= 30; d++) day(d, d <= 5 ? 100 * d : 0)];
    expect(SkylineData.forBrand(thin, now), same(SkylineData.plain));

    final full = [for (var d = 1; d <= 30; d++) day(d, d <= 7 ? 100 * d : 0)];
    final city = SkylineData.forBrand(full, now);
    expect(city.heights[6], 1);
    expect(city.heights[7], 0);
    expect(city.today, 6);
    expect(city.lit, {6});
  });

  test('the plain skyline has one entry per building everywhere', () {
    const p = SkylineData.plain;
    expect(p.payments.length, p.heights.length);
    expect(p.today, p.heights.length - 1);
  });
}
