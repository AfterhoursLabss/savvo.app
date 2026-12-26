import 'dart:math' as math;

import '../../core/format/date.dart';
import '../../data/models/category.dart';
import '../../data/models/transaction.dart';
import '../../data/month_cycle.dart';
import '../../data/transaction_store.dart';
import '../insights/report_period.dart';

/// One category's part of a [Recap].
class RecapCategory {
  /// Creates a line.
  const RecapCategory(this.category, this.payments, this.paise, this.share);

  /// The category.
  final Category category;

  /// How many payments.
  final int payments;

  /// How much, in paise.
  final int paise;

  /// Part of everything spent, 0 to 1.
  final double share;
}

/// What happened to the user's money in one week, month or year: the figures
/// a recap card is drawn from.
///
/// Only counted payments, like everywhere else. Anything that can't be known
/// is null rather than guessed: a day before the first payment Savvo ever
/// logged isn't called a day without spending.
class Recap {
  Recap._({
    required this.period,
    required this.from,
    required this.to,
    required this.now,
    required this.payments,
    required this.paise,
    required this.categories,
    required this.days,
    required this.known,
    required this.amounts,
    required this.previousPaise,
  });

  /// The recap of the [period] containing [anchor], or null when there's too
  /// little in it to say something about.
  static Recap? of(
    List<Transaction> transactions, {
    required ReportPeriod period,
    required DateTime anchor,
    required DateTime now,
    MonthCycle cycle = const MonthCycle(),
  }) {
    final (from, to) = period.rangeAround(anchor, cycle: cycle);
    final spends = [
      for (final t in transactions)
        if (t.countsAsSpend) t,
    ];
    final inside = [
      for (final t in spends)
        if (!t.date.isBefore(from) && t.date.isBefore(to)) t,
    ]..sort((a, b) => a.date.compareTo(b.date));
    if (inside.length < _fewest(period)) return null;

    final paise = inside.fold(0, (s, t) => s + t.amountPaise);
    final byCategory = <Category, (int, int)>{};
    final byDay = <DateTime, (int, int)>{};
    for (final t in inside) {
      final (n, p) = byCategory[t.category] ?? (0, 0);
      byCategory[t.category] = (n + 1, p + t.amountPaise);
      final day = DateTime(t.date.year, t.date.month, t.date.day);
      final (dn, dp) = byDay[day] ?? (0, 0);
      byDay[day] = (dn + 1, dp + t.amountPaise);
    }
    final categories = [
      for (final MapEntry(key: c, value: (n, p)) in byCategory.entries)
        RecapCategory(c, n, p, p / paise),
    ]..sort((a, b) => b.paise.compareTo(a.paise));

    final first = spends
        .map((t) => t.date)
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final firstDay = DateTime(first.year, first.month, first.day);
    final days = <DaySpend>[];
    final known = <bool>[];
    for (
      var d = from;
      d.isBefore(to);
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      final (n, p) = byDay[d] ?? (0, 0);
      days.add(DaySpend(d, p, payments: n));
      known.add(!d.isBefore(firstDay) && !d.isAfter(now));
    }

    // Compared only with a stretch that was logged from its first day, and
    // only once this one is over.
    final (pFrom, pTo) = period.previousRangeAround(from, cycle: cycle);
    final before = [
      for (final t in spends)
        if (!t.date.isBefore(pFrom) && t.date.isBefore(pTo)) t.amountPaise,
    ];
    final comparable =
        !now.isBefore(to) &&
        first.isBefore(pFrom) &&
        before.length >= _fewest(period);

    return Recap._(
      period: period,
      from: from,
      to: to,
      now: now,
      payments: inside.length,
      paise: paise,
      categories: categories,
      days: days,
      known: known,
      amounts: [for (final t in inside) t.amountPaise],
      previousPaise: comparable ? before.fold<int>(0, (a, b) => a + b) : null,
    );
  }

  /// Fewest payments worth a recap.
  static int _fewest(ReportPeriod period) => switch (period) {
    ReportPeriod.week => 3,
    ReportPeriod.month => 8,
    ReportPeriod.year => 25,
  };

  /// Week, month (the user's money month) or year.
  final ReportPeriod period;

  /// First day, and the first day after it.
  final DateTime from, to;

  /// When it was made.
  final DateTime now;

  /// "Week 51", "December" or "2026".
  String get title => switch (period) {
    ReportPeriod.week => 'Week ${isoWeek(from)}',
    ReportPeriod.month => formatMonth(DateTime(monthYear, month)),
    ReportPeriod.year => '${from.year}',
  };

  /// "Your week 51 recap is ready", on Home and in the notification.
  String get readyLine =>
      'Your ${period == ReportPeriod.week ? title.toLowerCase() : title} '
      'recap is ready';

  /// Number of payments.
  final int payments;

  /// Everything spent, in paise.
  final int paise;

  /// Where it went, most first.
  final List<RecapCategory> categories;

  /// Every day of it, oldest first.
  final List<DaySpend> days;

  /// Whether Savvo was logging on each of [days], and the day has come.
  final List<bool> known;

  /// Every payment's amount in paise, in the order they were made.
  final List<int> amounts;

  /// Spent in the one before, or null when that can't be compared.
  final int? previousPaise;

  /// Stable id, to remember it was seen. A year still going has its own, so
  /// it comes back once it's over.
  String get id =>
      '${period.name}-${from.year}-${from.month}-${from.day}'
      '${isOver ? '' : '-so-far'}';

  /// The calendar month a month's recap is called after: the one most of its
  /// days fall in. Months one after the other never share one, whichever day
  /// they start on.
  int get month => (from.day <= 15 ? from.month : from.month % 12 + 1);

  /// Whether the last day has passed.
  bool get isOver => !now.isBefore(to);

  /// Last day it covers: today while it's still going.
  DateTime get lastDay => isOver
      ? DateTime(to.year, to.month, to.day - 1)
      : DateTime(now.year, now.month, now.day);

  /// The year that month is in.
  int get monthYear => month < from.month ? from.year + 1 : from.year;

  /// "14 – 20 December 2026".
  String get dates => '${formatDateRange(from, lastDay)} ${lastDay.year}';

  /// The category most of it went to.
  RecapCategory get top => categories.first;

  /// The day with the most spending.
  DaySpend get biggestDay => days.reduce((a, b) => b.paise > a.paise ? b : a);

  /// Whether day [i] passed without spending anything.
  bool isQuiet(int i) => known[i] && days[i].payments == 0;

  /// Days that passed without spending anything.
  int get quietDays => [
    for (var i = 0; i < days.length; i++)
      if (isQuiet(i)) i,
  ].length;

  /// The most of those in a row.
  int get longestQuiet {
    var best = 0, run = 0;
    for (var i = 0; i < days.length; i++) {
      run = isQuiet(i) ? run + 1 : 0;
      best = math.max(best, run);
    }
    return best;
  }

  /// Change from the one before in whole percent (−12 is 12% less), or null
  /// when that can't be compared.
  int? get change {
    final before = previousPaise;
    if (before == null || before == 0) return null;
    return ((paise - before) * 100 / before).round();
  }

  /// Spent in each calendar month, January first (years only).
  List<int> get months {
    final list = List.filled(12, 0);
    for (final d in days) {
      list[d.day.month - 1] += d.paise;
    }
    return list;
  }

  /// The first [count] categories, and the rest together when there are more
  /// ("Everything else"), so what's listed always adds up.
  (List<RecapCategory>, RecapCategory?) split(int count) {
    if (categories.length <= count) return (categories, null);
    final rest = categories.skip(count - 1);
    final p = rest.fold(0, (s, c) => s + c.paise);
    return (
      categories.take(count - 1).toList(),
      RecapCategory(
        Category.other,
        rest.fold(0, (s, c) => s + c.payments),
        p,
        p / paise,
      ),
    );
  }
}

/// The week of the year [d] is in, counted the way calendars do (ISO: weeks
/// start on Monday, week 1 has the year's first Thursday).
int isoWeek(DateTime d) {
  final thursday = DateTime.utc(d.year, d.month, d.day + 4 - d.weekday);
  final first = DateTime.utc(thursday.year);
  return thursday.difference(first).inDays ~/ 7 + 1;
}

/// "38%", or "<1%" for the last crumbs.
String shareLabel(double share) {
  final p = (share * 100).round();
  return p == 0 && share > 0 ? '<1%' : '$p%';
}

/// Which recaps there are.
abstract final class RecapShelf {
  /// A year can be looked back on from this day of December.
  static const yearFrom = 15;

  /// Every recap of [period] there is, newest first, at most [limit]. Weeks
  /// and months once they're over; the current year from mid-December.
  static List<Recap> all(
    List<Transaction> transactions, {
    required ReportPeriod period,
    required DateTime now,
    MonthCycle cycle = const MonthCycle(),
    int limit = 60,
  }) {
    final spends = transactions.where((t) => t.countsAsSpend);
    if (spends.isEmpty) return const [];
    final first = spends
        .map((t) => t.date)
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final list = <Recap>[];
    final current =
        period == ReportPeriod.year &&
        now.month == DateTime.december &&
        now.day >= yearFrom;
    for (var back = current ? 0 : -1; list.length < limit; back--) {
      final anchor = period.shift(now, back, cycle: cycle);
      final (_, to) = period.rangeAround(anchor, cycle: cycle);
      if (!to.isAfter(first)) break;
      final recap = Recap.of(
        transactions,
        period: period,
        anchor: anchor,
        now: now,
        cycle: cycle,
      );
      if (recap != null) list.add(recap);
    }
    return list;
  }

  /// The recap to mention on Home: one that came out in the last few days
  /// and hasn't been [seen], the longest stretch first.
  static Recap? fresh(
    List<Transaction> transactions, {
    required DateTime now,
    required Set<String> seen,
    MonthCycle cycle = const MonthCycle(),
  }) {
    for (final (period, days) in const [
      (ReportPeriod.year, 14),
      (ReportPeriod.month, 7),
      (ReportPeriod.week, 4),
    ]) {
      final latest = all(
        transactions,
        period: period,
        now: now,
        cycle: cycle,
        limit: 1,
      ).firstOrNull;
      if (latest == null || seen.contains(latest.id)) continue;
      if (!latest.isOver || now.difference(latest.to).inDays < days) {
        return latest;
      }
    }
    return null;
  }
}
