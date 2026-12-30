import '../core/analytics.dart';
import 'package:flutter/cupertino.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'month_cycle.dart';

/// Which colour scheme the app uses.
enum AppThemeMode {
  /// Follow the phone's light/dark setting.
  system('System', CupertinoIcons.circle_lefthalf_fill),

  /// Always light.
  light('Light', CupertinoIcons.sun_max_fill),

  /// Always dark.
  dark('Dark', CupertinoIcons.moon_fill);

  const AppThemeMode(this.label, this.icon);

  /// Name shown in Settings.
  final String label;

  /// Icon shown in Settings.
  final IconData icon;

  /// The forced brightness, or null to follow the system.
  Brightness? get brightness => switch (this) {
    AppThemeMode.system => null,
    AppThemeMode.light => Brightness.light,
    AppThemeMode.dark => Brightness.dark,
  };
}

/// Which typeface the app uses.
enum AppFont {
  /// Savvo's own style: Figtree, with Tenor Sans for big numbers and
  /// headings. The default.
  savvo('Savvo', 'Figtree'),

  /// The phone's font: SF Pro on iPhone, Roboto on Android.
  system('System', null);

  const AppFont(this.label, this.family);

  /// Name shown in Settings.
  final String label;

  /// Bundled font family, or null for the system font.
  final String? family;
}

/// User preferences that survive restarts: theme, text style, monthly
/// income and budget, and bank SMS settings.
///
/// Backed by [SharedPreferences] (small key-value storage on the device).
/// Every setter saves immediately and notifies listeners.
class SettingsStore extends ChangeNotifier {
  /// Creates a store over already-loaded [prefs].
  SettingsStore(this._prefs);

  /// Loads preferences from the device.
  static Future<SettingsStore> load() async {
    final prefs = await SharedPreferences.getInstance();
    // Recap notifications came after the other two: someone who had turned
    // both of those off doesn't want a third. Settled once, so that turning
    // the others on or off later doesn't move this one.
    if (!prefs.containsKey(_recapNotesKey)) {
      final wantsAny =
          (prefs.getBool(_confirmSavedKey) ?? true) ||
          (prefs.getBool(_eveningKey) ?? true);
      await prefs.setBool(_recapNotesKey, wantsAny);
    }
    return SettingsStore(prefs);
  }

  final SharedPreferences _prefs;

  static const _themeKey = 'theme_mode';
  static const _budgetKey = 'monthly_budget_paise';
  static const _incomeKey = 'monthly_income_paise';
  static const _cycleKey = 'month_start_day';
  static const _onboardedKey = 'onboarding_done';
  static const _tourKey = 'tour_done';
  static const _insightsSeenKey = 'insights_visited';
  static const _addedByHandKey = 'added_by_hand';
  static const _questsHiddenKey = 'quests_hidden';
  static const _tourXpKey = 'tour_xp';
  static const _badgesKey = 'badges';
  static const _shareXpKey = 'share_xp';
  static const _shareDayKey = 'share_xp_day';
  static const _unlocksKey = 'unlocks';
  static const _unlocksCheckedKey = 'unlocks_grandfathered';

  /// XP the tour is worth.
  static const tourReward = 140;
  static const _fontKey = 'font';
  static const _smsKey = 'sms_enabled';
  static const _usageStatsKey = 'usage_stats';
  static const _balanceWatchKey = 'balance_watch_since_ms';
  static const _smsScanKey = 'sms_last_scan_ms';
  static const _dismissedGapsKey = 'dismissed_balance_gaps';
  static const _permissionPromptKey = 'permission_prompt_ms';
  static const _dismissedVisitsKey = 'dismissed_app_visits';
  static const _seenRecapsKey = 'seen_recaps';
  static const _deletedSmsKey = 'deleted_sms';
  static const _confirmSavedKey = 'confirm_saved_payments';
  static const _eveningKey = 'evening_reminder';
  static const _recapNotesKey = 'recap_notes';
  static const _eveningTimeKey = 'evening_reminder_minutes';
  static const _reviewedAllKey = 'reviewed_all_ms';
  static const _toConfirmKey = 'payments_to_confirm';
  static const _backgroundSaveKey = 'saved_in_background';
  static const _widgetKey = 'widget_snapshot';

  /// Budget used until the user sets one: ₹30,000.
  static const defaultBudgetPaise = 3000000;

  /// Current theme choice. Defaults to [AppThemeMode.system].
  AppThemeMode get themeMode => AppThemeMode.values.firstWhere(
    (m) => m.name == _prefs.getString(_themeKey),
    orElse: () => AppThemeMode.system,
  );

  /// Saves the theme choice.
  Future<void> setThemeMode(AppThemeMode mode) async {
    await _prefs.setString(_themeKey, mode.name);
    notifyListeners();
  }

  /// Current text style. Defaults to [AppFont.savvo].
  AppFont get font => AppFont.values.firstWhere(
    (f) => f.name == _prefs.getString(_fontKey),
    orElse: () => AppFont.savvo,
  );

  /// Saves the text style.
  Future<void> setFont(AppFont font) async {
    await _prefs.setString(_fontKey, font.name);
    notifyListeners();
  }

  /// Whether anonymous usage stats are sent ([Analytics]). On unless the
  /// user turned it off in Settings.
  bool get usageStats => _prefs.getBool(_usageStatsKey) ?? true;

  /// Saves the usage stats choice and applies it straight away.
  Future<void> setUsageStats({required bool on}) async {
    await _prefs.setBool(_usageStatsKey, on);
    await Analytics.setEnabled(on);
    notifyListeners();
  }

  /// Whether the user turned on reading bank SMS (Android).
  bool get smsEnabled => _prefs.getBool(_smsKey) ?? false;

  /// Saves the SMS on/off choice. Turning it on for the first time starts
  /// the balance check ([balanceWatchSince]).
  Future<void> setSmsEnabled(bool on) async {
    await _prefs.setBool(_smsKey, on);
    if (on) {
      await startBalanceWatch();
      Analytics.log(AnalyticsEvent.smsOn);
    }
    notifyListeners();
  }

  /// When Savvo started watching bank balances: "Missing amount" cards only
  /// ask about money that left after this. The first SMS import reads months
  /// of messages, and gaps from before Savvo was installed (when nothing could
  /// have caught a small payment) would only alarm people. Null until bank
  /// SMS is turned on.
  DateTime? get balanceWatchSince {
    final ms = _prefs.getInt(_balanceWatchKey);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// Starts the balance check now, unless it already started. Also run once
  /// at launch for people who turned SMS on before this existed.
  Future<void> startBalanceWatch() async {
    if (_prefs.containsKey(_balanceWatchKey)) return;
    await _prefs.setInt(
      _balanceWatchKey,
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  /// When bank SMS were last scanned, or null if never.
  DateTime? get lastSmsScan {
    final ms = _prefs.getInt(_smsScanKey);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// Forgets the last scan so the next one re-reads the last 6 months
  /// (already-imported SMS are skipped).
  Future<void> clearLastSmsScan() => _prefs.remove(_smsScanKey);

  /// Records the time of the last SMS scan.
  Future<void> setLastSmsScan(DateTime at) =>
      _prefs.setInt(_smsScanKey, at.millisecondsSinceEpoch);

  /// Monthly spending budget in paise.
  int get monthlyBudgetPaise => _prefs.getInt(_budgetKey) ?? defaultBudgetPaise;

  /// True once a budget was saved (not just the default).
  bool get hasBudget => _prefs.containsKey(_budgetKey);

  /// True once the first-run welcome screens were finished or skipped.
  bool get onboardingDone => _prefs.getBool(_onboardedKey) ?? false;

  /// Marks the welcome screens as done.
  Future<void> setOnboardingDone() async {
    await _prefs.setBool(_onboardedKey, true);
    notifyListeners();
  }

  /// True once the product tour was finished or skipped.
  bool get tourDone => _prefs.getBool(_tourKey) ?? false;

  /// Marks the tour as done, or (false) asks for it again from Settings.
  Future<void> setTourDone({bool done = true}) async {
    // From now on XP is recorded explicitly (0 if the tour was skipped), so
    // the "finished before XP was saved" grant in [tourXp] no longer applies.
    if (done && _prefs.getInt(_tourXpKey) == null) {
      await _prefs.setInt(_tourXpKey, 0);
    }
    await _prefs.setBool(_tourKey, done);
    notifyListeners();
  }

  /// True once the user opened Insights (a getting-started quest).
  bool get insightsVisited => _prefs.getBool(_insightsSeenKey) ?? false;

  /// Records that Insights was opened.
  Future<void> setInsightsVisited() async {
    if (insightsVisited) return;
    await _prefs.setBool(_insightsSeenKey, true);
    notifyListeners();
  }

  /// True once a payment the user had typed in was merged with its bank SMS.
  /// It no longer reads as typed, but the getting-started quest stays done.
  bool get addedByHand => _prefs.getBool(_addedByHandKey) ?? false;

  /// Records that the user had typed in a payment.
  Future<void> markAddedByHand() async {
    if (addedByHand) return;
    await _prefs.setBool(_addedByHandKey, true);
    notifyListeners();
  }

  /// XP earned from the tour. Kept forever: replaying the tour doesn't add
  /// or reset it. People who finished the tour before XP was saved get it.
  int get tourXp =>
      _prefs.getInt(_tourXpKey) ??
      (tourDone && onboardingDone ? tourReward : 0);

  /// Badge ids earned so far (see `badgeCatalog`).
  Set<String> get badges => {
    ...?_prefs.getStringList(_badgesKey),
    if (tourXp > 0) 'sharp_eye',
  };

  /// Records the tour reward once; later calls change nothing.
  Future<void> awardTour() async {
    if (_prefs.getInt(_tourXpKey) == tourReward) return;
    await _prefs.setInt(_tourXpKey, tourReward);
    await earnBadge('sharp_eye');
  }

  /// XP the first share of a day is worth.
  static const shareReward = 20;

  /// XP earned by sharing cards, over all days.
  int get shareXp => _prefs.getInt(_shareXpKey) ?? 0;

  /// Whether sharing a card on [day] still earns [shareReward].
  bool canEarnShareXp(DateTime day) =>
      _prefs.getString(_shareDayKey) != _dayId(day);

  /// Adds [shareReward] for the first card shared on [day]. Returns false,
  /// and adds nothing, when that day's was already earned.
  Future<bool> earnShareXp(DateTime day) async {
    if (!canEarnShareXp(day)) return false;
    await _prefs.setString(_shareDayKey, _dayId(day));
    await _prefs.setInt(_shareXpKey, shareXp + shareReward);
    notifyListeners();
    return true;
  }

  static String _dayId(DateTime d) => '${d.year}-${d.month}-${d.day}';

  /// Id of the "Payday month" unlock: until it is claimed, months start on
  /// the 1st whatever day was saved. Matches `Unlock.paydayMonth.name`.
  static const paydayUnlock = 'paydayMonth';

  /// Features the user has claimed with XP (ids from `unlockCatalog`).
  Set<String> get unlocked => {...?_prefs.getStringList(_unlocksKey)};

  /// True once the feature [id] was claimed.
  bool isUnlocked(String id) => unlocked.contains(id);

  /// Records [id] as claimed (idempotent).
  Future<void> unlock(String id) async {
    final list = _prefs.getStringList(_unlocksKey) ?? const [];
    if (list.contains(id)) return;
    await _prefs.setStringList(_unlocksKey, [...list, id]);
    notifyListeners();
  }

  /// Once, when unlocks arrive in an update: someone who already set a
  /// budget, a payday or their own categories keeps them, so nothing they
  /// use disappears. New installs (onboarding not done yet) start locked.
  Future<void> grandfatherUnlocks({required bool hasCustomCategories}) async {
    if (_prefs.getBool(_unlocksCheckedKey) ?? false) return;
    if (onboardingDone) {
      if (hasBudget) await unlock('budget');
      if (savedMonthStartDay != 1) await unlock(paydayUnlock);
      if (hasCustomCategories) await unlock('customCategories');
    }
    await _prefs.setBool(_unlocksCheckedKey, true);
  }

  /// Saves a badge as earned (idempotent).
  Future<void> earnBadge(String id) async {
    final list = _prefs.getStringList(_badgesKey) ?? const [];
    if (list.contains(id)) return;
    await _prefs.setStringList(_badgesKey, [...list, id]);
    notifyListeners();
  }

  /// True when the getting-started card was closed or completed.
  bool get questsHidden => _prefs.getBool(_questsHiddenKey) ?? false;

  /// Hides (or shows again) the getting-started card.
  Future<void> setQuestsHidden({bool hidden = true}) async {
    await _prefs.setBool(_questsHiddenKey, hidden);
    notifyListeners();
  }

  /// Ids of "Missing amount" cards the user chose to ignore.
  Set<String> get dismissedGaps =>
      (_prefs.getStringList(_dismissedGapsKey) ?? const []).toSet();

  /// Hides a "Missing amount" card for good. Keeps the newest 200 ids.
  Future<void> dismissGap(String id) async {
    final list = [
      ...?_prefs.getStringList(_dismissedGapsKey),
      if (!dismissedGaps.contains(id)) id,
    ];
    final kept = list.length > 200 ? list.sublist(list.length - 200) : list;
    await _prefs.setStringList(_dismissedGapsKey, kept);
    notifyListeners();
  }

  /// Shows an ignored "Missing amount" card again (Undo).
  Future<void> undismissGap(String id) async {
    final list = _prefs.getStringList(_dismissedGapsKey) ?? const [];
    await _prefs.setStringList(_dismissedGapsKey, [
      for (final d in list)
        if (d != id) d,
    ]);
    notifyListeners();
  }

  /// When what's still off (SMS, alerts, usage access) was last explained,
  /// by onboarding or the permissions sheet. Null if never.
  DateTime? get lastPermissionPrompt {
    final ms = _prefs.getInt(_permissionPromptKey);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// Remembers that it was explained at [at].
  Future<void> setLastPermissionPrompt(DateTime at) =>
      _prefs.setInt(_permissionPromptKey, at.millisecondsSinceEpoch);

  /// Ids of "Did you pay?" cards the user answered No to.
  Set<String> get dismissedVisits =>
      (_prefs.getStringList(_dismissedVisitsKey) ?? const []).toSet();

  /// Stops asking about these payment app visits ("Did you pay?" → No).
  /// Keeps the newest 200 ids.
  Future<void> dismissVisits(Iterable<String> ids) async {
    final before = dismissedVisits;
    final list = [
      ...?_prefs.getStringList(_dismissedVisitsKey),
      for (final id in {...ids})
        if (!before.contains(id)) id,
    ];
    final kept = list.length > 200 ? list.sublist(list.length - 200) : list;
    await _prefs.setStringList(_dismissedVisitsKey, kept);
    notifyListeners();
  }

  /// Asks about these visits again (Undo).
  Future<void> undismissVisits(Iterable<String> ids) async {
    final drop = ids.toSet();
    final list = _prefs.getStringList(_dismissedVisitsKey) ?? const [];
    await _prefs.setStringList(_dismissedVisitsKey, [
      for (final d in list)
        if (!drop.contains(d)) d,
    ]);
    notifyListeners();
  }

  /// Ids of recaps the user has opened, so Home stops mentioning them.
  Set<String> get seenRecaps =>
      (_prefs.getStringList(_seenRecapsKey) ?? const []).toSet();

  /// Remembers that recap [id] was opened. Keeps the newest 30.
  Future<void> markRecapSeen(String id) async {
    final list = _prefs.getStringList(_seenRecapsKey) ?? const [];
    if (list.contains(id)) return;
    final next = [...list, id];
    await _prefs.setStringList(
      _seenRecapsKey,
      next.length > 30 ? next.sublist(next.length - 30) : next,
    );
    notifyListeners();
  }

  /// Whether a quiet notification confirms payments saved from bank SMS. On
  /// by default; nothing shows until Android allows notifications.
  bool get confirmSaved => _prefs.getBool(_confirmSavedKey) ?? true;

  /// Saves the "Confirm saved payments" choice.
  Future<void> setConfirmSaved({required bool on}) async {
    await _prefs.setBool(_confirmSavedKey, on);
    notifyListeners();
  }

  /// Whether the evening reminder about small payments is on. On by default;
  /// nothing shows until Android allows notifications.
  bool get eveningReminder => _prefs.getBool(_eveningKey) ?? true;

  /// Saves the "Evening reminder" choice.
  Future<void> setEveningReminder({required bool on}) async {
    await _prefs.setBool(_eveningKey, on);
    notifyListeners();
  }

  /// Whether a notification says when a new recap is ready. On by default,
  /// except for someone who had already turned the other two off (see
  /// [load]).
  bool get recapNotes => _prefs.getBool(_recapNotesKey) ?? true;

  /// Saves the "New recaps" choice.
  Future<void> setRecapNotes({required bool on}) async {
    await _prefs.setBool(_recapNotesKey, on);
    notifyListeners();
  }

  /// When the evening reminder shows, in minutes after midnight. 9:00 pm
  /// until the user picks a time.
  int get eveningReminderMinutes => _prefs.getInt(_eveningTimeKey) ?? 21 * 60;

  /// Saves the evening reminder's time (wrapped into one day).
  Future<void> setEveningReminderMinutes(int minutes) async {
    await _prefs.setInt(_eveningTimeKey, minutes % (24 * 60));
    notifyListeners();
  }

  /// When the user last went through everything waiting for review, or null.
  DateTime? get reviewedAllAt {
    final ms = _prefs.getInt(_reviewedAllKey);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// Records that nothing is waiting for review any more.
  Future<void> setReviewedAllAt(DateTime at) async {
    await _prefs.setInt(_reviewedAllKey, at.millisecondsSinceEpoch);
    notifyListeners();
  }

  /// Adds payments (by id) to the next "saved" notification. Re-reads the
  /// disk first: the background task empties this list on its own copy.
  Future<void> addPaymentsToConfirm(Iterable<String> ids) async {
    await _prefs.reload();
    await _prefs.setStringList(_toConfirmKey, [
      ...{...?_prefs.getStringList(_toConfirmKey), ...ids},
    ]);
  }

  /// Returns the ids waiting to be confirmed and empties the list.
  Future<List<String>> takePaymentsToConfirm() async {
    await _prefs.reload();
    final ids = _prefs.getStringList(_toConfirmKey) ?? const [];
    if (ids.isNotEmpty) await _prefs.remove(_toConfirmKey);
    return ids;
  }

  /// Saves what the Android home screen widget draws. The widget watches this
  /// value (`SavvoApplication.kt`), so it's only written when it changed, and
  /// listeners aren't told: nothing in the app shows it.
  Future<void> saveWidgetSnapshot(String json) async {
    if (_prefs.getString(_widgetKey) != json) {
      await _prefs.setString(_widgetKey, json);
    }
  }

  /// Notes that the background task saved payments, so an open app knows to
  /// read them ([takeSavedInBackground]).
  Future<void> markSavedInBackground() =>
      _prefs.setBool(_backgroundSaveKey, true);

  /// True once after the background task saved payments.
  Future<bool> takeSavedInBackground() async {
    await _prefs.reload();
    if (!(_prefs.getBool(_backgroundSaveKey) ?? false)) return false;
    await _prefs.remove(_backgroundSaveKey);
    return true;
  }

  /// Bank SMS payments the user deleted, as keys from `deletedSmsKey` (a
  /// hash and a time, never the text), so the next scan leaves them out.
  Set<String> get deletedSms =>
      (_prefs.getStringList(_deletedSmsKey) ?? const []).toSet();

  /// Remembers a deleted bank SMS payment. Keeps the newest 200 keys, far
  /// more than the day of overlap between scans needs.
  Future<void> rememberDeletedSms(String key) async {
    final list = [
      ...?_prefs.getStringList(_deletedSmsKey),
      if (!deletedSms.contains(key)) key,
    ];
    final kept = list.length > 200 ? list.sublist(list.length - 200) : list;
    await _prefs.setStringList(_deletedSmsKey, kept);
  }

  /// Forgets a deleted payment that was put back (Undo).
  Future<void> forgetDeletedSms(String key) async {
    final list = _prefs.getStringList(_deletedSmsKey) ?? const [];
    await _prefs.setStringList(_deletedSmsKey, [
      for (final d in list)
        if (d != key) d,
    ]);
  }

  /// Day the user's money month starts (their salary day), 1–28. 1 means
  /// calendar months, which is also what applies until "Payday month" is
  /// unlocked ([paydayUnlock]).
  int get monthStartDay => isUnlocked(paydayUnlock) ? savedMonthStartDay : 1;

  /// The start day as saved, whether or not "Payday month" is unlocked.
  int get savedMonthStartDay => (_prefs.getInt(_cycleKey) ?? 1).clamp(1, 28);

  /// The user's money month (see [MonthCycle]).
  MonthCycle get cycle => MonthCycle(monthStartDay);

  /// Saves the start day (clamped to 1–28).
  Future<void> setMonthStartDay(int day) async {
    await _prefs.setInt(_cycleKey, day.clamp(1, 28));
    notifyListeners();
  }

  /// Monthly income the user entered (salary…), in paise; 0 when not set.
  /// Home shows income minus this month's spending, which can go negative.
  int get monthlyIncomePaise => _prefs.getInt(_incomeKey) ?? 0;

  /// True once the user entered an income.
  bool get hasIncome => monthlyIncomePaise > 0;

  /// Saves the monthly income; 0 removes it. Negative values are ignored.
  Future<void> setMonthlyIncome(int paise) async {
    if (paise < 0) return;
    await _prefs.setInt(_incomeKey, paise);
    notifyListeners();
  }

  /// Saves the monthly budget. Negative values are ignored.
  Future<void> setMonthlyBudget(int paise) async {
    if (paise < 0) return;
    await _prefs.setInt(_budgetKey, paise);
    notifyListeners();
  }
}

/// Exposes the [SettingsStore] to the widget tree and rebuilds dependents
/// when a setting changes.
class SettingsScope extends InheritedNotifier<SettingsStore> {
  /// Wraps [child] with access to [settings].
  const SettingsScope({
    super.key,
    required SettingsStore settings,
    required super.child,
  }) : super(notifier: settings);

  /// Returns the nearest settings and subscribes [context] to changes.
  static SettingsStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SettingsScope>();
    assert(scope != null, 'No SettingsScope found above this widget.');
    return scope!.notifier!;
  }

  /// Returns the nearest settings without subscribing (for callbacks).
  static SettingsStore read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<SettingsScope>();
    assert(scope != null, 'No SettingsScope found above this widget.');
    return scope!.notifier!;
  }
}
