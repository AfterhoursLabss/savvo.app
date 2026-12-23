import '../../data/models/transaction.dart';
import '../notifications/payment_apps.dart';
import 'usage_source.dart';

/// One stretch of time a payment app was open.
class AppSession {
  /// Creates a session, made of [visits] when it joins several.
  const AppSession({
    required this.packageName,
    required this.start,
    required this.end,
    this.visits = const [],
  });

  /// Android package of the payment app.
  final String packageName;

  /// When it came to the front.
  final DateTime start;

  /// When it went away.
  final DateTime end;

  /// The separate times the app was in front that were joined into this
  /// session, oldest first. Empty when there was only one.
  final List<({DateTime start, DateTime end})> visits;

  /// The part of this session that began at or after [time] (the user
  /// answered about everything before it), or null if there is none.
  AppSession? from(DateTime time) {
    if (!start.isBefore(time)) return this;
    final rest = [
      for (final v in visits)
        if (!v.start.isBefore(time)) v,
    ];
    if (rest.isEmpty) return null;
    return AppSession(
      packageName: packageName,
      start: rest.first.start,
      end: rest.last.end,
      visits: rest,
    );
  }

  /// "Google Pay".
  String get appName => paymentApps[packageName]?.name ?? 'a payment app';

  /// Id for remembering that the user said "No": the app and when this
  /// ended. A "No" covers the app up to that moment, never what comes
  /// after it (see [answeredUntil]).
  String get id => '$packageName|${end.millisecondsSinceEpoch}';

  @override
  bool operator ==(Object other) =>
      other is AppSession &&
      other.packageName == packageName &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(packageName, start, end);
}

/// Screens inside one app come and go (scan → pay → PIN), and people pop
/// back to check a payment went through; gaps up to this long are one
/// session.
const sessionJoinGap = Duration(minutes: 3);

/// Turns start/end [events] (oldest first) into sessions, oldest first.
/// An end without a start (opened before the events begin) or a start
/// without an end is left out.
List<AppSession> buildSessions(List<UsageEvent> events) {
  final open = <String, DateTime>{};
  final sessions = <AppSession>[];
  for (final e in [...events]..sort((a, b) => a.time.compareTo(b.time))) {
    if (e.start) {
      final since = open[e.packageName];
      // Still "open" from long ago: Android never said it closed (the app
      // was killed). Start over, or this visit would swallow the hours
      // between.
      if (since == null || e.time.difference(since) > sessionJoinGap) {
        open[e.packageName] = e.time;
      }
      continue;
    }
    final start = open.remove(e.packageName);
    if (start == null) continue;
    final i = sessions.lastIndexWhere((s) => s.packageName == e.packageName);
    if (i >= 0 && start.difference(sessions[i].end) <= sessionJoinGap) {
      final last = sessions[i];
      sessions[i] = AppSession(
        packageName: e.packageName,
        start: last.start,
        end: e.time,
        visits: [
          if (last.visits.isEmpty)
            (start: last.start, end: last.end)
          else
            ...last.visits,
          (start: start, end: e.time),
        ],
      );
    } else {
      sessions.add(
        AppSession(packageName: e.packageName, start: start, end: e.time),
      );
    }
  }
  return sessions..sort((a, b) => a.start.compareTo(b.start));
}

/// Shortest session that could be a payment (open, type, PIN).
const minPaymentSession = Duration(seconds: 5);

/// A payment logged from this long before a session to this long after it
/// (bank SMS can be slow) explains it.
const sessionMatchBefore = Duration(minutes: 2);

/// See [sessionMatchBefore].
const sessionMatchAfter = Duration(minutes: 10);

/// The last moment of [s] the user already answered about, or null: a "No"
/// to this app ([dismissed] ids), or a payment they added from the card.
///
/// Opening the app again after that is a new visit to ask about, even
/// moments later, when [buildSessions] joins it to the answered one.
DateTime? answeredUntil(
  AppSession s,
  List<Transaction> all,
  Set<String> dismissed,
) {
  DateTime? latest;
  void consider(DateTime t) {
    if (t.isBefore(s.start) || t.isAfter(s.end)) return;
    if (latest == null || t.isAfter(latest!)) latest = t;
  }

  final prefix = '${s.packageName}|';
  for (final id in dismissed) {
    if (!id.startsWith(prefix)) continue;
    final ms = int.tryParse(id.substring(prefix.length));
    if (ms != null) consider(DateTime.fromMillisecondsSinceEpoch(ms));
  }
  for (final t in all) {
    if (t.source == TransactionSource.manual && t.app == s.appName) {
      consider(t.date);
    }
  }
  return latest;
}

/// Payment app [sessions] in the last [lookback] before [now] with no
/// payment logged around them (in [all], either way, from any source):
/// probably money sent that left no SMS or alert. Newest first, without
/// what the user already answered ([answeredUntil]): the app opened again
/// after a "No" is asked about on its own.
///
/// Never adds anything: the card asks the user.
List<AppSession> findUnloggedSessions(
  List<AppSession> sessions,
  List<Transaction> all, {
  required DateTime now,
  Set<String> dismissed = const {},
  Duration lookback = const Duration(hours: 24),
}) {
  final cutoff = now.subtract(lookback);
  final found = <AppSession>[];
  for (final whole in sessions) {
    final answered = answeredUntil(whole, all, dismissed);
    // Ends exactly at the answer: nothing new since.
    if (answered == whole.end) continue;
    final s = answered == null ? whole : whole.from(answered);
    if (s == null || s.end.isBefore(cutoff)) continue;
    if (s.end.difference(s.start) < minPaymentSession) continue;
    final explained = all.any(
      (t) =>
          !t.date.isBefore(s.start.subtract(sessionMatchBefore)) &&
          !t.date.isAfter(s.end.add(sessionMatchAfter)) &&
          // Logged before the answer: it can't be this payment.
          (answered == null || t.date.isAfter(answered)),
    );
    if (!explained) found.add(s);
  }
  return found..sort((a, b) => b.start.compareTo(a.start));
}
