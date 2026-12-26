import '../../widgets/flat_pen.dart';
import '../insights/report_period.dart';
import '../share/share_card.dart';
import 'card_palette.dart';
import 'card_words.dart';
import 'monthly_designs.dart';
import 'recap.dart';
import 'weekly_designs.dart';
import 'yearly_design.dart';

/// A [Recap] as a picture. Which design and colours it gets follows from the
/// week, month or year itself, so a recap always looks the same, and none
/// looks like the ones around it:
///
/// * weeks take turns with eight designs and seven palettes, so a week only
///   looks like another one 56 weeks away,
/// * every month of the year has its own postcard, on another colour each
///   year,
/// * the year is a film poster, in other colours each year.
class RecapCard extends ShareCard {
  /// Creates the card of [recap].
  const RecapCard(this.recap);

  /// What it's about.
  final Recap recap;

  /// Weeks since Monday 1 January 2024.
  static int weekNumber(DateTime monday) =>
      DateTime.utc(
        monday.year,
        monday.month,
        monday.day,
      ).difference(DateTime.utc(2024)).inDays ~/
      7;

  /// Which design it gets: the same number, the same design.
  int get design => switch (recap.period) {
    ReportPeriod.week => weekNumber(recap.from) % WeeklyDesigns.all.length,
    ReportPeriod.month => recap.month - 1,
    ReportPeriod.year => 0,
  };

  /// What it is, for a sentence: "a train ticket".
  String get look => switch (recap.period) {
    ReportPeriod.week => WeeklyDesigns.looks[design],
    ReportPeriod.month => 'a postcard from ${recap.title}',
    ReportPeriod.year => 'a film poster',
  };

  /// Its colours.
  CardPalette get palette =>
      CardPalette.all[switch (recap.period) {
            ReportPeriod.week => weekNumber(recap.from),
            ReportPeriod.month => recap.monthYear + recap.month,
            ReportPeriod.year => recap.from.year - 2025,
          } %
          CardPalette.all.length];

  @override
  String get kind => recap.period.name;

  @override
  bool get hasAmounts => true;

  @override
  String get fileName => switch (recap.period) {
    ReportPeriod.week =>
      'savvo-week-${isoWeek(recap.from)}-${recap.lastDay.year}',
    ReportPeriod.month =>
      'savvo-${recap.monthYear}-${recap.month.toString().padLeft(2, '0')}',
    ReportPeriod.year => 'savvo-${recap.from.year}',
  };

  @override
  CardFooterColors get footer => (
    background: palette.deep,
    accent: palette == CardPalette.butter
        ? CardPalette.butter.background
        : palette.lit,
  );

  @override
  String get message {
    final quiet = recap.quietDays == 0
        ? ''
        : ' ${count(recap.quietDays, 'day')} without spending anything.';
    final name = recap.period == ReportPeriod.week
        ? recap.title.toLowerCase()
        : recap.title;
    return 'My $name in ${count(recap.payments, 'payment')}, '
        '${leading(recap)}.$quiet';
  }

  @override
  String describe({required bool amounts}) => [
    'Recap of ${recap.title}, ${recap.dates}',
    count(recap.payments, 'payment'),
    if (amounts) '${wholeRupees(recap.paise)} spent',
    for (final t in recap.categories.take(5))
      '${t.category.label} '
          '${amounts ? wholeRupees(t.paise) : shareLabel(t.share)}',
    if (recap.quietDays > 0)
      '${count(recap.quietDays, 'day')} without spending',
    if (comparison(recap) case final change?)
      '$change than last ${recap.period.name}',
  ].join('. ');

  @override
  void paint(FlatPen pen, {required bool amounts}) => switch (recap.period) {
    ReportPeriod.week => WeeklyDesigns.all[design],
    ReportPeriod.month => MonthlyDesigns.paint,
    ReportPeriod.year => YearlyDesign.paint,
  }(pen, recap, palette, amounts);

  @override
  bool operator ==(Object other) =>
      other is RecapCard && identical(other.recap, recap);

  @override
  int get hashCode => identityHashCode(recap);
}
