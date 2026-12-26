import 'dart:convert';

import '../../core/format/currency.dart';
import '../../data/month_cycle.dart';
import '../../data/transaction_store.dart';
import '../../widgets/skyline.dart';

/// Days before the month the snapshot starts, so the small widget can show
/// the last seven days on the 1st too.
const _before = 6;

/// Everything the Android home screen widget needs to draw itself while
/// Savvo is closed, as JSON: the days of this money month and the next, and
/// a title and total for both. With the next month in it, the widget turns
/// over by itself at midnight, whether or not Savvo was opened.
///
/// ```json
/// {"first": "2026-11-25",
///  "heights": [0, 52.1, …], "payments": [0, 3, …], "amounts": ["₹0", …],
///  "months": [{"title": "Spent in December", "start": 6, "days": 31,
///              "total": "₹28,997"}, …]}
/// ```
///
/// Lists have one entry per day from `first`; `start` is an index into them.
/// Heights compare days with each other and have no unit. It stays in the
/// app's private storage; read by `WidgetSnapshot.kt`.
String widgetSnapshot(TransactionStore store, MonthCycle cycle) {
  final now = store.now;
  final from = cycle.startOf(now);
  final next = cycle.endOf(now);
  final end = cycle.endOf(next);
  final days = store.spendByDay(
    DateTime(from.year, from.month, from.day - _before),
    end,
  );
  final thisMonth = cycle.lengthOf(now);
  return jsonEncode({
    'first': _iso(days.first.day),
    'heights': [
      for (final d in days)
        (SkylineData.soften(d.paise / 100) * 10).round() / 10,
    ],
    'payments': [for (final d in days) d.payments],
    'amounts': [for (final d in days) _whole(d.paise)],
    'months': [
      {
        'title': _title(cycle, now),
        'start': _before,
        'days': thisMonth,
        'total': _whole(store.spentBetween(from, next)),
      },
      {
        'title': _title(cycle, next),
        'start': _before + thisMonth,
        'days': cycle.lengthOf(next),
        'total': _whole(store.spentBetween(next, end)),
      },
    ],
  });
}

/// "Spent in December", or "Spent 25 Nov – 24 Dec" from a salary day.
String _title(MonthCycle cycle, DateTime day) => cycle.isCalendar
    ? 'Spent in ${cycle.label(day)}'
    : 'Spent ${cycle.label(day)}';

/// Whole rupees, like every total in the app.
String _whole(int paise) => formatRupees((paise / 100).round() * 100);

String _iso(DateTime d) =>
    '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';
