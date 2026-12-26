import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/core/strings.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/features/insights/report_period.dart';
import 'package:savvo/features/recap/recap.dart';
import 'package:savvo/features/recap/recap_card.dart';
import 'package:savvo/features/recap/weekly_designs.dart';

import '../../support/recording_pen.dart';

void main() {
  const categories = [
    Category.food, Category.groceries, Category.travel, Category.bills, //
    Category.health, Category.fuel, Category.shopping,
  ];
  // Something most days for two years, a different amount every time.
  final payments = [
    for (var i = 0; i < 1500; i++)
      if (i % 11 != 0)
        Transaction(
          id: '$i',
          amountPaise: 5100 + (i * 7919) % 240000,
          payee: 'Ramesh Kumar',
          category: categories[(i * 5) % 7],
          date: DateTime(2025, 1, 6, 9 + i * 12),
        ),
  ];
  final now = DateTime(2027, 1, 20);
  RecapCard card(ReportPeriod period, DateTime anchor) =>
      RecapCard(Recap.of(payments, period: period, anchor: anchor, now: now)!);

  final weeks = [
    for (var i = 1; i < 100; i++)
      card(ReportPeriod.week, DateTime(2025, 1, 6 + i * 7)),
  ];
  final months = [
    for (var m = 2; m <= 23; m++) card(ReportPeriod.month, DateTime(2025, m)),
  ];
  final years = [
    for (final y in [2025, 2026]) card(ReportPeriod.year, DateTime(y)),
  ];

  test('no two weeks of a year look the same', () {
    for (var i = 0; i < weeks.length; i++) {
      for (var j = i + 1; j < weeks.length && j < i + 53; j++) {
        expect(
          weeks[i].design == weeks[j].design &&
              weeks[i].palette == weeks[j].palette,
          isFalse,
          reason: '${weeks[i].recap.title} and ${weeks[j].recap.title}',
        );
      }
      if (i > 0) expect(weeks[i].design, isNot(weeks[i - 1].design));
    }
    expect({for (final w in weeks) w.design}.length, WeeklyDesigns.all.length);
  });

  test('every month has its own postcard, and changes colour each year', () {
    expect({for (final m in months.skip(10)) m.design}.length, 12);
    for (var i = 12; i < months.length; i++) {
      expect(months[i].design, months[i - 12].design);
      expect(months[i].palette, isNot(months[i - 12].palette));
    }
    expect(years[0].palette, isNot(years[1].palette));
  });

  test('amounts and names stay off the card until asked for', () {
    for (final c in [...weeks.take(8), ...months.take(12), ...years]) {
      final hidden = RecordingPen.read(c, amounts: false);
      final shown = RecordingPen.read(c, amounts: true);
      final reason = '${c.kind} ${c.design}';
      expect(hidden.join(' '), isNot(contains('₹')), reason: reason);
      expect(c.message, isNot(contains('₹')), reason: reason);
      expect(c.describe(amounts: false), isNot(contains('₹')), reason: reason);
      expect(shown.join(' '), contains('₹'), reason: reason);
      expect(shown.join(' '), isNot(contains('Ramesh')), reason: reason);
    }
  });

  test('every card says where to get Savvo', () {
    for (final c in [weeks.first, months.first, years.first]) {
      final words = RecordingPen.read(c, amounts: false);
      expect(words, contains(AppStrings.playUrl.replaceFirst('https://', '')));
      expect(c.caption, endsWith('Download: ${AppStrings.playUrl}'));
    }
  });

  test('says what the week was', () {
    final c = weeks.first;
    expect(c.message, startsWith('My week '));
    expect(c.fileName, matches(RegExp(r'^savvo-week-\d+-2025$')));
    expect(months.first.fileName, 'savvo-2025-02');
    expect(years.last.fileName, 'savvo-2026');
  });

  testWidgets('comes out as a story-sized picture', (tester) async {
    final png = await tester.runAsync(() => weeks.first.toPng(amounts: false));
    final image = await tester.runAsync(() => decodeImageFromList(png!));
    expect((image!.width, image.height), (1080, 1920));
  });
}
