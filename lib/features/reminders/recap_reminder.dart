import '../../data/models/transaction.dart';
import '../../data/month_cycle.dart';
import '../insights/report_period.dart';
import '../recap/recap.dart';
import '../recap/recap_card.dart';
import 'reminder_taps.dart';

/// Hour of the day a new recap is mentioned, on the day it comes out.
const recapHour = 10;

/// One "your recap is ready" notification, waiting for its moment.
typedef RecapNotice = ({
  ReportPeriod period,
  DateTime at,
  String title,
  String body,
  String payload,
});

/// The recap notifications to schedule: the next week, month and year to come
/// out, at most one of each.
///
/// Only recaps that already have enough payments, so what a notification
/// promises is there when it's tapped, and never one that was [seen]. When two
/// come out on the same day only the longer one is mentioned. Nobody who
/// stopped using Savvo gets any: a new week needs new payments.
List<RecapNotice> recapNotices(
  List<Transaction> transactions, {
  required DateTime now,
  required Set<String> seen,
  MonthCycle cycle = const MonthCycle(),
}) {
  final notices = <RecapNotice>[];
  // Longest first: it wins the day.
  for (final period in ReportPeriod.values.reversed) {
    for (final back in const [-1, 0]) {
      final anchor = period.shift(now, back, cycle: cycle);
      final (from, to) = period.rangeAround(anchor, cycle: cycle);
      // The year comes out before it's over.
      final at = period == ReportPeriod.year
          ? DateTime(
              from.year,
              DateTime.december,
              RecapShelf.yearFrom,
              recapHour,
            )
          : DateTime(to.year, to.month, to.day, recapHour);
      if (!at.isAfter(now) || notices.any((n) => n.at == at)) continue;
      final recap = Recap.of(
        transactions,
        period: period,
        anchor: anchor,
        now: now,
        cycle: cycle,
      );
      if (recap == null || seen.contains(recap.id)) continue;
      final look = RecapCard(recap).look;
      notices.add((
        period: period,
        at: at,
        title: recap.readyLine,
        body: switch (period) {
          ReportPeriod.week => 'This one is $look. Tap to see your week.',
          ReportPeriod.month => 'It’s $look. Tap to see your month.',
          ReportPeriod.year => 'It’s $look. Tap to see your year.',
        },
        payload: OpenRecap(period, from).payload,
      ));
      break;
    }
  }
  return notices;
}
