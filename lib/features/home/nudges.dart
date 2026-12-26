import '../../core/format/currency.dart';
import '../../core/format/date.dart';
import '../../data/categorize.dart';
import '../../data/month_cycle.dart';
import '../../data/models/category.dart';
import '../../data/models/transaction.dart';

/// What kind of message a [Nudge] is; decides its label and colour.
enum NudgeKind {
  /// Something to act on soon: over budget, spending jumped, fees.
  headsUp('Heads up'),

  /// Good news: on track, saved, spent less.
  win('Nice'),

  /// A money tip based on the user's own spending.
  tip('Tip'),

  /// A light, friendly observation about habits.
  fun('Fun fact');

  const NudgeKind(this.label);

  /// Short label shown on the card.
  final String label;
}

/// One message on Home's "Savvo noticed" cards.
class Nudge {
  /// Creates a nudge.
  const Nudge({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.priority,
    this.category,
  });

  /// Stable id for the rule that made it (for keys and tests).
  final String id;

  /// Heads up, win, tip or fun fact.
  final NudgeKind kind;

  /// One short line.
  final String title;

  /// One or two sentences with the numbers.
  final String body;

  /// Higher shows first.
  final int priority;

  /// Category the nudge is about, for its tile; null for general ones.
  final Category? category;
}

/// Writes Home's nudges from the payments, budget and income, fully on the
/// device with rules (no AI, nothing sent anywhere).
///
/// Every number uses counted payments only (`countsAsSpend`), so it agrees
/// with the rest of the app. Rules skip themselves when there is too little
/// data to say something true; the voice is friendly and never scolds.
abstract final class NudgeEngine {
  /// Most cards shown at once.
  static const maxNudges = 8;

  /// Builds the nudges for [now], best first. "This month" is the user's
  /// [cycle] (from their salary day).
  static List<Nudge> build({
    required List<Transaction> transactions,
    required DateTime now,
    required int budgetPaise,
    required int incomePaise,
    MonthCycle cycle = const MonthCycle(),
  }) {
    final c = _Context(transactions, now, cycle);
    if (c.thisMonth.isEmpty) return const [];
    final out = <Nudge>[
      ...?_budget(c, budgetPaise),
      ...?_income(c, incomePaise),
      ..._categoryChanges(c),
      ...?_topCategory(c),
      ...?_delivery(c),
      ...?_quickCommerce(c),
      ...?_lateNight(c),
      ...?_smallSpends(c),
      ...?_weekends(c),
      ...?_subscriptions(c),
      ...?_wants(c),
      ...?_cash(c),
      ...?_charges(c),
      ...?_invested(c),
      ...?_noSpendToday(c),
      ...?_biggest(c),
    ]..sort((a, b) => b.priority.compareTo(a.priority));
    return out.take(maxNudges).toList(growable: false);
  }

  // ---- Budget and income ----------------------------------------------------

  static List<Nudge>? _budget(_Context c, int budget) {
    if (budget <= 0) return null;
    final spent = c.spent;
    final daysLeft = c.daysInMonth - c.day + 1;
    if (spent > budget) {
      final want = c.topWant;
      return [
        Nudge(
          id: 'budget-over',
          kind: NudgeKind.headsUp,
          priority: 100,
          title: "You're ${_r(spent - budget)} past your budget",
          body: want == null
              ? 'A quieter few days until the 1st will help most.'
              : 'Easing off ${want.label} for the next $daysLeft '
                    'day${daysLeft == 1 ? '' : 's'} helps the most.',
        ),
      ];
    }
    if (c.day < 5) return null; // too early to project
    final projected = spent * c.daysInMonth ~/ c.day;
    final perDay = (budget - spent) ~/ daysLeft;
    if (projected > budget * 105 ~/ 100) {
      return [
        Nudge(
          id: 'budget-pace',
          kind: NudgeKind.headsUp,
          priority: 90,
          title: 'On pace for ${_r(projected)} this month',
          body:
              "That's ${_r(projected - budget)} over budget. About "
              '${_r(perDay)} a day for the next $daysLeft days lands '
              'you right on target.',
        ),
      ];
    }
    return [
      Nudge(
        id: 'budget-ok',
        kind: NudgeKind.win,
        priority: 62,
        title: 'Right on track',
        body: daysLeft == 1
            ? 'Last day of the ${c.cycle.noun} and ${_r(budget - spent)} '
                  'still in the budget. Nicely done.'
            : '${_r(budget - spent)} left for $daysLeft days: about '
                  '${_r(perDay)} a day.',
      ),
    ];
  }

  static List<Nudge>? _income(_Context c, int income) {
    if (income <= 0) return null;
    final kept = income - c.spent;
    if (kept < 0) {
      final wants = c.wantsPresent.take(2).map((x) => x.label).join(' and ');
      return [
        Nudge(
          id: 'income-over',
          kind: NudgeKind.headsUp,
          priority: 98,
          title: 'Spending is ahead of your income',
          body:
              '${_r(-kept)} more than you earn this month.'
              '${wants.isEmpty ? '' : ' Pausing $wants until the 1st is the quickest fix.'}',
        ),
      ];
    }
    final rate = kept * 100 ~/ income;
    if (rate >= 20) {
      return [
        Nudge(
          id: 'income-saved',
          kind: NudgeKind.win,
          priority: 64,
          title: '$rate% of your income is still yours',
          body:
              'Moving part of the ${_r(kept)} into savings or an SIP '
              'now makes it stick.',
        ),
      ];
    }
    return [
      Nudge(
        id: 'income-low',
        kind: NudgeKind.tip,
        priority: 80,
        title: 'Only $rate% of your income is left',
        body:
            '${_r(kept)} to last ${c.daysInMonth - c.day + 1} '
            'days. Saving 20% a month is a healthy goal to aim for.',
      ),
    ];
  }

  // ---- Categories -----------------------------------------------------------

  static List<Nudge> _categoryChanges(_Context c) {
    if (c.day < 7) return const [];
    final now = c.byCategory(c.thisMonth);
    final before = c.byCategory(c.lastMonthSoFar);
    if (before.isEmpty) return const [];
    (Category, int, int)? up;
    (Category, int, int)? down;
    for (final cat in {...now.keys, ...before.keys}) {
      if (!_comparable(cat)) continue;
      final a = now[cat] ?? 0;
      final b = before[cat] ?? 0;
      if (b < 50000 && a < 50000) continue; // under ₹500 both: noise
      if (a - b >= 50000 && (b == 0 || (a - b) * 100 ~/ b >= 30)) {
        if (up == null || a - b > up.$2 - up.$3) up = (cat, a, b);
      }
      if (b - a >= 50000 && b > 0 && (b - a) * 100 ~/ b >= 30) {
        if (down == null || b - a > down.$3 - down.$2) down = (cat, a, b);
      }
    }
    final last = c.lastName;
    return [
      if (up case (final cat, final a, final b))
        Nudge(
          id: 'cat-up-${cat.id}',
          kind: NudgeKind.headsUp,
          priority: 85,
          category: cat,
          title: b == 0
              ? '${cat.label} is new this month'
              : '${cat.label} is up ${(a - b) * 100 ~/ b}% vs $last',
          body:
              '${_r(a - b)} more than by this time ${c.cycle.isCalendar ? 'in ' : ''}$last'
              '${_mostly(c.biggestIn(cat))}.',
        ),
      if (down case (final cat, final a, final b))
        Nudge(
          id: 'cat-down-${cat.id}',
          kind: NudgeKind.win,
          priority: 66,
          category: cat,
          title: '${cat.label} is down ${(b - a) * 100 ~/ b}%',
          body:
              '${_r(b - a)} less than by this time ${c.cycle.isCalendar ? 'in ' : ''}$last. '
              'Whatever you changed, it is working.',
        ),
    ];
  }

  static List<Nudge>? _topCategory(_Context c) {
    final totals = c.byCategory(c.thisMonth)
      ..removeWhere((cat, _) => !_comparable(cat));
    if (totals.length < 2 || c.spent < 100000) return null;
    final top = totals.entries.reduce((a, b) => a.value >= b.value ? a : b);
    final share = top.value * 100 ~/ c.spent;
    final count = c.thisMonth.where((t) => t.category == top.key).length;
    return [
      Nudge(
        id: 'top-${top.key.id}',
        kind: NudgeKind.fun,
        priority: 45,
        category: top.key,
        title: '${top.key.label} is your favourite this month',
        body:
            '${_r(top.value)} across $count '
            'payment${count == 1 ? '' : 's'}: $share% of everything you spent.',
      ),
    ];
  }

  // ---- Habits ---------------------------------------------------------------

  static final _deliveryApps = RegExp(
    r'swiggy|zomato|eatsure|domino|pizza ?hut|kfc|mcdonald|faasos|box8',
    caseSensitive: false,
  );

  static List<Nudge>? _delivery(_Context c) {
    final orders = c.thisMonth
        .where((t) => _deliveryApps.hasMatch(t.payee))
        .toList();
    if (orders.length < 3) return null;
    final total = _sum(orders);
    final names = {
      for (final t in orders)
        if (RegExp('swiggy', caseSensitive: false).hasMatch(t.payee))
          'Swiggy'
        else if (RegExp('zomato', caseSensitive: false).hasMatch(t.payee))
          'Zomato',
    };
    final who = names.isEmpty
        ? 'Your delivery apps know'
        : '${(names.toList()..sort()).join(' & ')} ${names.length == 1 ? 'knows' : 'know'}';
    final avg = total ~/ orders.length;
    return [
      Nudge(
        id: 'delivery',
        kind: NudgeKind.fun,
        priority: 58,
        category: Category.food,
        title: '$who you by name',
        body:
            '${orders.length} orders this month, ${_r(total)}. '
            'Two fewer a week saves about ${_r(avg * 8)} a month.',
      ),
    ];
  }

  static final _quickApps = RegExp(
    r'blinkit|zepto|instamart|bigbasket|bb ?now|dunzo|flipkart minutes',
    caseSensitive: false,
  );

  static List<Nudge>? _quickCommerce(_Context c) {
    final orders = c.thisMonth
        .where((t) => _quickApps.hasMatch(t.payee))
        .toList();
    if (orders.length < 4) return null;
    return [
      Nudge(
        id: 'quick',
        kind: NudgeKind.tip,
        priority: 55,
        category: Category.groceries,
        title: '10-minute deliveries, ${orders.length} times',
        body:
            '${_r(_sum(orders))} this month. One planned weekly '
            'grocery run usually costs less than many quick ones.',
      ),
    ];
  }

  static List<Nudge>? _lateNight(_Context c) {
    final late = c.thisMonth
        .where(
          (t) =>
              (t.date.hour >= 22 || t.date.hour < 4) &&
              (t.category == Category.food || _deliveryApps.hasMatch(t.payee)),
        )
        .toList();
    if (late.length < 3) return null;
    return [
      Nudge(
        id: 'late',
        kind: NudgeKind.fun,
        priority: 50,
        category: Category.food,
        title: 'Midnight cravings',
        body:
            '${late.length} food orders after 10 PM this month, '
            '${_r(_sum(late))}. No judgement, just noticing.',
      ),
    ];
  }

  static List<Nudge>? _smallSpends(_Context c) {
    final small = c.thisMonth.where((t) => t.amountPaise < 20000).toList();
    if (small.length < 15) return null;
    return [
      Nudge(
        id: 'small',
        kind: NudgeKind.tip,
        priority: 52,
        title: 'Small things add up',
        body:
            '${small.length} payments under ₹200 came to '
            '${_r(_sum(small))} this month. Chai, snacks and '
            'autos are the usual suspects.',
      ),
    ];
  }

  static List<Nudge>? _weekends(_Context c) {
    final from = DateTime(c.now.year, c.now.month, c.now.day - 28);
    var weekend = 0, weekday = 0;
    for (final t in c.spends) {
      if (t.date.isBefore(from)) continue;
      if (t.date.weekday >= DateTime.saturday) {
        weekend += t.amountPaise;
      } else {
        weekday += t.amountPaise;
      }
    }
    // 4 weeks: 8 weekend days, 20 weekdays.
    final perWeekend = weekend ~/ 8, perWeekday = weekday ~/ 20;
    if (weekend < 100000 || perWeekday == 0) return null;
    final ratio = perWeekend / perWeekday;
    if (ratio < 1.8) return null;
    return [
      Nudge(
        id: 'weekend',
        kind: NudgeKind.fun,
        priority: 48,
        title: 'Weekends cost you ${ratio.toStringAsFixed(1)}× more',
        body:
            '${_r(perWeekend)} a weekend day vs '
            '${_r(perWeekday)} on weekdays, over the last 4 weeks.',
      ),
    ];
  }

  /// Same payee, similar amount, in at least 2 of the last 3 months.
  static List<Nudge>? _subscriptions(_Context c) {
    final from = DateTime(c.now.year, c.now.month - 2);
    final byPayee = <String, List<Transaction>>{};
    for (final t in c.spends) {
      if (t.date.isBefore(from) || t.amountPaise > 300000) continue;
      if (t.category == Category.transfer || t.category == Category.cash) {
        continue;
      }
      byPayee.putIfAbsent(payeeKey(t.payee), () => []).add(t);
    }
    final subs = <Transaction>[];
    for (final list in byPayee.values) {
      final months = {for (final t in list) t.date.year * 12 + t.date.month};
      if (months.length < 2) continue;
      final amounts = list.map((t) => t.amountPaise).toList()..sort();
      if (amounts.last > amounts.first * 11 ~/ 10) continue; // varies: not one
      subs.add(list.first); // newest
    }
    if (subs.length < 2) return null;
    final names = subs.take(3).map((t) => t.payee).join(', ');
    return [
      Nudge(
        id: 'subs',
        kind: NudgeKind.tip,
        priority: 60,
        category: Category.bills,
        title: '${subs.length} repeat payments ≈ ${_r(_sum(subs))} a month',
        body: '$names${subs.length > 3 ? '…' : ''}. Still using all of them?',
      ),
    ];
  }

  static List<Nudge>? _wants(_Context c) {
    if (c.day < 10 || c.spent < 500000) return null;
    var needs = 0, wants = 0;
    for (final t in c.thisMonth) {
      if (_needs.contains(t.category)) needs += t.amountPaise;
      if (_wantsSet.contains(t.category)) wants += t.amountPaise;
    }
    if (needs + wants == 0) return null;
    final share = wants * 100 ~/ (needs + wants);
    if (share < 40) return null;
    return [
      Nudge(
        id: 'wants',
        kind: NudgeKind.tip,
        priority: 57,
        title: 'Wants are $share% of your spending',
        body:
            'The 50/30/20 rule keeps wants near 30%. '
            '${c.wantsPresent.take(2).map((x) => x.label).join(' and ')} '
            'are the easiest to trim.',
      ),
    ];
  }

  static List<Nudge>? _cash(_Context c) {
    final cash = c.thisMonth.where((t) => t.category == Category.cash);
    final total = _sum(cash);
    if (total < 300000) return null;
    return [
      Nudge(
        id: 'cash',
        kind: NudgeKind.tip,
        priority: 54,
        category: Category.cash,
        title: '${_r(total)} taken out as cash',
        body:
            'Cash is easy to lose track of. Add what you spend it on with + '
            'so the month adds up.',
      ),
    ];
  }

  static List<Nudge>? _charges(_Context c) {
    final total = _sum(
      c.thisMonth.where((t) => t.category == Category.charges),
    );
    if (total < 10000) return null;
    return [
      Nudge(
        id: 'charges',
        kind: NudgeKind.headsUp,
        priority: 70,
        category: Category.charges,
        title: '${_r(total)} in bank charges',
        body:
            'Minimum-balance and SMS fees are often avoidable. Worth a call '
            'to your bank.',
      ),
    ];
  }

  static List<Nudge>? _invested(_Context c) {
    final total = _sum(
      c.thisMonth.where((t) => t.category == Category.investment),
    );
    if (total <= 0) return null;
    return [
      Nudge(
        id: 'invested',
        kind: NudgeKind.win,
        priority: 63,
        category: Category.investment,
        title: '${_r(total)} invested this month',
        body: 'Future you says thanks. Keep it going.',
      ),
    ];
  }

  static List<Nudge>? _noSpendToday(_Context c) {
    if (c.now.hour < 14) return null;
    final today = c.spends.any(
      (t) =>
          t.date.year == c.now.year &&
          t.date.month == c.now.month &&
          t.date.day == c.now.day,
    );
    if (today) return null;
    return [
      const Nudge(
        id: 'no-spend',
        kind: NudgeKind.win,
        priority: 61,
        title: 'No spending today so far',
        body: 'A quiet day for your wallet. Those add up too.',
      ),
    ];
  }

  static List<Nudge>? _biggest(_Context c) {
    if (c.thisMonth.length < 5) return null;
    final t = c.thisMonth.reduce(
      (a, b) => a.amountPaise >= b.amountPaise ? a : b,
    );
    return [
      Nudge(
        id: 'biggest',
        kind: NudgeKind.fun,
        priority: 35,
        category: t.category,
        title: 'Biggest payment: ${_r(t.amountPaise)}',
        body: 'To ${t.payee} on ${t.date.day} ${formatMonth(t.date)}.',
      ),
    ];
  }

  // ---- Helpers --------------------------------------------------------------

  /// Categories that are about money moving, not habits.
  static bool _comparable(Category c) =>
      c != Category.transfer &&
      c != Category.cash &&
      c != Category.other &&
      c != Category.investment &&
      c != Category.income;

  static final _needs = <Category>{
    Category.groceries,
    Category.bills,
    Category.home,
    Category.health,
    Category.education,
    Category.emi,
    Category.fuel,
  };

  static final _wantsSet = <Category>{
    Category.food,
    Category.shopping,
    Category.entertainment,
    Category.personalCare,
    Category.gifts,
    Category.travel,
  };

  static String _mostly(Transaction? t) =>
      t == null ? '' : ', mostly ${t.payee} (${_r(t.amountPaise)})';

  /// Whole rupees (rounded): nudges talk in round numbers.
  static String _r(int paise) => formatRupees((paise / 100).round() * 100);

  static int _sum(Iterable<Transaction> list) =>
      list.fold(0, (s, t) => s + t.amountPaise);
}

/// Precomputed slices of the data the rules share.
class _Context {
  _Context(List<Transaction> all, this.now, this.cycle)
    : spends = [
        for (final t in all)
          if (t.countsAsSpend) t,
      ] {
    final start = cycle.startOf(now);
    lastMonthStart = cycle.shift(now, -1);
    // The same point in the previous cycle, for fair comparisons.
    final cut = lastMonthStart.add(now.difference(start));
    // Last month may be shorter: never run on into this one.
    final lastCut = cut.isBefore(start)
        ? cut
        : start.subtract(const Duration(minutes: 1));
    thisMonth = [
      for (final t in spends)
        if (!t.date.isBefore(start) && !t.date.isAfter(now)) t,
    ];
    lastMonthSoFar = [
      for (final t in spends)
        if (!t.date.isBefore(lastMonthStart) && !t.date.isAfter(lastCut)) t,
    ];
    spent = NudgeEngine._sum(thisMonth);
    daysInMonth = cycle.lengthOf(now);
    day = cycle.dayOf(now);
  }

  /// The user's money month.
  final MonthCycle cycle;

  /// Day of the cycle today (1 on the start day).
  late final int day;

  /// "October" for calendar months, else "last cycle".
  String get lastName =>
      cycle.isCalendar ? formatMonth(lastMonthStart) : 'last cycle';

  final DateTime now;
  final List<Transaction> spends;
  late final List<Transaction> thisMonth;
  late final List<Transaction> lastMonthSoFar;
  late final DateTime lastMonthStart;
  late final int spent;
  late final int daysInMonth;

  Map<Category, int> byCategory(List<Transaction> list) {
    final m = <Category, int>{};
    for (final t in list) {
      m.update(
        t.category,
        (v) => v + t.amountPaise,
        ifAbsent: () => t.amountPaise,
      );
    }
    return m;
  }

  /// "Want" categories spent on this month, biggest first.
  late final List<Category> wantsPresent = () {
    final m = byCategory(thisMonth)
      ..removeWhere((c, _) => !NudgeEngine._wantsSet.contains(c));
    return (m.entries.toList()..sort((a, b) => b.value.compareTo(a.value)))
        .map((e) => e.key)
        .toList();
  }();

  Category? get topWant => wantsPresent.isEmpty ? null : wantsPresent.first;

  Transaction? biggestIn(Category c) {
    Transaction? best;
    for (final t in thisMonth) {
      if (t.category == c &&
          (best == null || t.amountPaise > best.amountPaise)) {
        best = t;
      }
    }
    return best;
  }
}
