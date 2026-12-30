# Architecture

How the Savvo code is organised. Product decisions live in [BUILD_PLAN.md](BUILD_PLAN.md); rules in
[../CLAUDE.md](../CLAUDE.md).

## Folder layout

```
lib/
  main.dart                     Entry point: loads stores and runs SavvoApp
  app.dart                      SavvoApp: CupertinoApp, theme mode, scopes, ThemeReveal
  core/
    strings.dart                AppStrings: app name, full name and tagline
    theme/                      Design tokens: colours, text styles, spacing, radii, glass, CupertinoThemeData
    format/                     Formatting helpers (rupees, grouping while typing, dates)
  data/
    models/                     Immutable domain models: Transaction, Category
    db/                         Drift (SQLite) database: payments table, migrations (database.g.dart is generated)
    repositories/               TransactionRepository: Drift implementation (app) + in-memory (tests), sample data
    transaction_store.dart      ChangeNotifier the UI talks to; wraps a repository
    app_scope.dart              InheritedNotifier that exposes the store to the widget tree
    category_store.dart         CategoryStore: custom categories + learned payee rules, CategoryScope
    categorize.dart             Categorizer: rules → cash/charges → income → custom → merchants → mandates → people
    settings_store.dart         SettingsStore (theme mode, budget; SharedPreferences) + SettingsScope
  shell/
    app_shell.dart              4 tabs in an IndexedStack (own navigators), fade-through on switch
    shell_tabs.dart             ShellTabs: lets code outside the shell switch tabs (an unlock's "Try it")
    savvo_tab_bar.dart          Flat tab bar with centre + for Quick add (same on Android and iOS)
  features/
    home/                       Dashboard: month total over its skyline (MonthSkyline), what's left (LeftToSpend),
                                nudges (Noticed; figures in nudge_picture.dart, drawn by NudgeScenePainter; NoticedCard
                                to share one),
                                "Missing amount" questions (balance_gaps.dart), latest by day
    activity/                   Transactions list (filters, swipe, context menu) + transaction detail
    insights/                   Reports (Week / Month / Year by category, vs previous period)
    quick_add/                  Quick add sheet + rule-based phrase parser + home screen widget launches
    home_widget/                Android home screen widget: its figures (widgetSnapshot), kept current by HomeWidgetSync,
                                and the Settings row that adds it
    review/                     Card-by-card review of payments that need a category check
    export/                     Export report model + Excel/PDF builders + share (Settings → Export)
    intro/                      Loading screen: sunrise over the user's month, settling into Home's skyline
    recap/                      Recaps of a week, month and year: figures (Recap), which are out (RecapShelf), eight
                                weekly designs, twelve postcards, the yearly poster; list (Insights) and Home's line
    share/                      ShareCard (drawing → PNG), its footer with the Play link, share screen, ShareBridge
    categories/                 Categories screen, editor (custom categories), applyCategory (learn + toast)
    sms/                        Bank SMS: parser, importer (de-dup), SMS ↔ notification matching, sync service,
                                Android source, Settings UI
    notifications/              Payment app alerts (Android): allowlist, parser, importer, sync, Settings UI
    reminders/                  Savvo's own notifications: wording, evening and recap rules, Reminders service, tap routing, Settings
                                UI, Android notifier and the background task (background.dart)
    permissions/                Permissions page (opened from Settings) and the sheet explaining what's still off, at
                                most once a day; both take their copy from TrackingAccess
    app_update/                 Google Play's full-screen update window and the "Update Savvo" gate behind it
    app_usage/                  When payment apps were open (Android usage access): sessions, watcher,
                                Settings UI; feeds Home's "Did you pay with …?" card
    settings/                   Appearance, budget, about; money_editors.dart (budget and payday pickers)
    tour/                       Product tour, getting-started quests, XP, levels and badges
    unlocks/                    XP unlocks: catalogue + milestones, locked sheet, claim flow, celebration
  widgets/                      Shared widgets: FlatPen and Skyline (drawing), rows, RuledSection, SavvoSheet (every
                                popup), tiles, Pressable, RupeeFigure, FadeSlideIn, toast, SavvoLogo/SavvoMark (logo), SavvoWordmark, ThemeReveal, confetti
packages/savvo_sms/             Local Android plugin that reads the SMS inbox, so the background task can too
branding/                       Logo SVGs, HTML sources and rendered cover/poster/store graphics
tool/                           Scripts (make_icons.sh)
test/                           Mirrors lib/
docs/                           Build plan, architecture
```

## Data flow

```
savvo.sqlite (on device)  ⇄  DriftTransactionRepository  ⇄  TransactionStore (ChangeNotifier)  ⇄  AppScope  ⇄  Screens
```

- Screens call `AppScope.of(context)` to get the `TransactionStore`, read derived data from it
  (month total, grouped by day, totals by category) and call its methods to change data.
- The store notifies listeners after every change; `AppScope` is an `InheritedNotifier`, so dependent widgets
  rebuild automatically.
- The store keeps all payments in memory (newest first) and writes every change through to SQLite, so
  screens stay synchronous and fast while data survives restarts.
- Schema changes: edit `lib/data/db/database.dart`, bump `schemaVersion`, add a migration step, then run
  `dart run build_runner build --delete-conflicting-outputs` and commit the regenerated `database.g.dart`.

## Bank SMS flow (Android)

```
SmsBridge.kt (READ_SMS / RECEIVE_SMS, business senders only)
   → PlatformSmsSource → SmsSync (on enable: 6 months; on launch/resume: since last scan; live while open)
   → SmsImporter (SmsParser + de-dup + own-transfer pairing) → TransactionStore.addAll → SQLite
```

The inbox is read by the `savvo_sms` plugin (`packages/`), so the background task can read it too.

**The "saved" note.** `SmsSync.onSaved` (Savvo open) or `BankSmsReceiver.kt` (Savvo closed) starts one WorkManager
task with a two-minute wait; another SMS replaces it. Then `savvoBackground` (`lib/features/reminders/background.dart`)
opens its own database connection, scans new SMS, and shows one note for everything saved (`SavedConfirmation`).
Android may run it a few minutes late. Payments it logged show up when Savvo is next opened
(`SettingsStore.takeSavedInBackground`).

**The evening reminder.** `Reminders` schedules the next 14 evenings and plans again when payments, settings or the
permission change, leaving out days that need none (`eveningReminders`). Unopened for two weeks, it goes quiet.

**New recaps.** `recapNotices` plans one for the next week, month and year at 10 am on the day it comes out (Monday, the
first day of the next money month, 15 December), and only the longer one when two fall on the same day. A recap is
planned once it already has enough payments, so the notification never promises something that isn't there; the
background task plans again after logging an SMS. Opening the recap first cancels it.

When parser rules improve, bump `_categorizerVersion` in `main.dart`: on upgrade `repairSmsPayments`
(`lib/features/sms/sms_repair.dart`) re-reads stored SMS (direction, amount, cash names) and the inbox is
scanned once more. Totals always go through `Transaction.countsAsSpend` / `countsAsIncome`, which leave out
payments marked `excluded` (schema 4).

## Sharing a card (Android)

```
RecapCard / NoticedCard (ShareCard.toPng, 1080 × 1920) → ShareScreen → ShareBridge
   → ShareBridge.kt: WhatsApp, Instagram, X or Facebook directly (CardFileProvider, that one picture, cache only)
                     or MediaStore, Pictures/Savvo (Android 10+, no permission needed)
   → share_plus: any other app, and everything on iOS
```

The apps are looked up by package name (`<queries>` in the manifest); add one there and in `ShareBridge.APPS`.
Instagram and Facebook ignore text sent with a picture, so it's copied to the clipboard for them.

## Payment app alerts and missing money

Banks skip SMS for small UPI payments (HDFC: debits under ₹100), so three on-device layers fill the gap:

```
PaymentNotificationListener.kt (allowlisted payment apps only, only alerts with an amount; private queue)
   → NotificationBridge.kt → PlatformNotificationSource → NotificationSync (launch, resume, live)
   → NotificationImporter (NotificationParser, reusing SmsParser + Categorizer) → TransactionStore
```

1. **Alerts.** `paymentApps` (Dart) and `PAYMENT_APPS` (Kotlin) list the only packages read; keep them in
   sync. Nothing outside the list is stored; alerts that aren't payments are dropped when read.
2. **One payment, two sources.** `lib/features/sms/payment_match.dart`: same UPI reference and direction,
   or same amount and direction within 3 minutes (`anyPayee`: the app's contact name and the bank's UPI id
   rarely match; a look-alike payee only wins between candidates). Two alerts from different apps still
   need look-alike payees. `mergeSavedSmsAlertTwins` folds older duplicates on upgrade. Both importers
   merge instead of adding (`mergeSmsWithNotification`: the bank's values, the app's payee if the SMS had
   none, both texts kept). Same-app alerts a minute apart stay two payments.
3. **Balance gaps.** Bank SMS balances (schema 5: `account`, `balancePaise`) are compared in order per
   account (`findBalanceGaps`); a drop of more than ₹1 beyond the logged payments shows a "Missing amount"
   card on Home. Nothing is added without a tap; Ignore is remembered in `SettingsStore.dismissedGaps`.

4. **Money sent with no alert.** Google Pay and PhonePe don't notify about money you send. With Usage
   access, `UsageBridge.kt` (allowlisted packages only, start/end times) → `PlatformUsageSource` →
   `UsageWatch` (launch and resume, last 24 hours) → `buildSessions` / `findUnloggedSessions`
   (`lib/features/app_usage/app_sessions.dart`): a visit of 5 s or more with nothing logged from 2 min
   before to 10 min after (returns within 3 min join one visit) is asked about on Home, one at a time,
   newest first: "Did you pay with Google Pay?", a time chip, "1 of 3". Add opens Quick add with the time and
   app; payments added this way (manual, `app` set) also explain balance gaps. No is remembered in
   `SettingsStore.dismissedVisits` as the app and when the visit ended. An answer (No, or a payment added from
   the card) covers the app only up to that moment (`answeredUntil`): opening it again is asked about, even
   within the 3 minutes.

Fallback: the Android home screen widget (`QuickAddWidget.kt` → `LaunchBridge.kt` → `QuickAddLaunches`)
opens Quick add with a category picked. It works while Savvo is closed, so it never touches the database:
`widgetSnapshot` saves this month's and next month's days as JSON in the preferences, `SavvoApplication.kt` sees the
change and `WidgetArt.kt` paints the widget again, by day and by night. The background task saves it too. An inexact
alarm that doesn't wake the phone turns the day over at midnight. The eye's choice is kept on the Android side
(`savvo_widget` preferences). `widget_art_test.dart` keeps the Kotlin colours, names and category ids equal to Dart's. iPhone can't read other apps' alerts; it relies on balance gaps
from Shortcut-forwarded SMS and Quick add.

The parser is pure Dart (`lib/features/sms/sms_parser.dart`) and fully unit-tested; add a test case for every
new bank format before changing a rule. The raw SMS is stored with the payment (on device only) so the user
can see what was parsed.

## Promo

`promo/video/` holds the launch video: `src/promo.html` (every frame is a function of `?t=`) rendered by
`render.sh` with headless Chrome and ffmpeg into `savvo-promo-1080p.mp4`. `promo/images/` will hold stills.
`promo/launch/` holds the upright launch film for social apps, drawn on a canvas in time with its music; see its README.

## Packages

| Package | Why |
| --- | --- |
| cupertino_icons | iOS icon set |
| shared_preferences | Small on-device key-value storage for settings (theme, income, budget) |
| excel | Builds .xlsx exports on device |
| pdf | Builds PDF exports on device (with bundled Noto Sans for the ₹ glyph) |
| share_plus | System share sheet to save or send an export |
| path_provider | Temporary folder for export files |
| drift, drift_flutter (+ drift_dev, build_runner) | On-device SQLite database for payments |
| com.google.android.play:app-update (Android, Gradle) | Google Play's immediate update window (`AppUpdateBridge.kt`), no Flutter package needed |
| firebase_core, firebase_analytics | Anonymous usage stats (tab views and a few feature events, no SMS or amounts), off in Settings; skipped when `android/app/google-services.json` is missing |
| flutter_local_notifications | Shows the "saved" note and schedules the evening reminder, on the phone only |
| workmanager | Runs the two-minute wait before the "saved" note, also while Savvo is closed |
| timezone | The date type flutter_local_notifications schedules with; no time zone data is loaded |
| savvo_sms (`packages/`) | Reads the SMS inbox. A plugin because the background task has its own Flutter engine, where the app's own channels don't exist |
| androidx.core (Android) | Permission helpers for the SMS bridge, Notification access check |

No state-management package: `ChangeNotifier` + `InheritedNotifier` is enough at this size.

## Status

Build order from the plan:

- [ ] 1. Core without AI
  - [x] Design system (tokens, theme, dark mode)
  - [x] Tab shell
  - [x] Home dashboard
  - [x] Transaction list + detail (search, filter, swipe actions)
  - [x] Manual add (Quick add sheet, rule-based parser)
  - [x] Basic Insights report and Settings (budget)
  - [x] Branding: logo, icons, splash, cover, poster, store graphics
  - [x] Appearance setting (System / Light / Dark) with persisted settings
  - [x] Home as a skyline, rules instead of cards, flat tab bar (`feat/skyline-home`)
  - [x] Interaction pass: review flow, undo toasts, context menu, hero, motion
  - [x] Animated launch logo
  - [x] Export to Excel / PDF (24 h, 7 days, this month, last month, 6 months, year)
  - [x] "Savvo noticed" nudges on Home (`lib/features/home/nudges.dart`, rule-based, tested)
  - [x] Onboarding (`lib/features/onboarding/`) and gamified tour + quests (`lib/features/tour/`)
  - [x] Salary-day month cycle (`lib/data/month_cycle.dart`), custom export dates, dated Quick add
  - [x] Saved XP, levels and badges (`lib/features/tour/progress.dart`)
  - [x] XP unlocks with a celebration (`lib/features/unlocks/`)
  - [x] Money in / out everywhere (red ↗ / green ↙ arrows), monthly income on Home, automatic "not counted"
  - [x] Local database (Drift / SQLite)
  - [x] Savvo text style (Figtree, with Tenor Sans headings; the Afterhours Labs pair) with a System option
  - [x] Small payments without SMS: payment app alerts, SMS ↔ alert de-dup, balance gap cards, Quick add widget
  - [x] Money sent with no alert: usage access, "Did you pay with …?" cards
  - [x] 19 built-in categories, custom categories (with required description), learning from corrections
  - [x] Browse previous months (Activity chips) and periods (Insights navigator)
- [ ] 2. SMS on Android
  - [x] Rule-based parser (HDFC, SBI, ICICI, Axis, SBI Card, Paytm formats + generic), 34 format tests
  - [x] Import with de-duplication (stable id, reference, 3-minute window)
  - [x] Android bridge (permission, inbox read, live receiver; business senders only)
  - [x] Settings: on/off, first import (6 months), scan now, banks detected; live toast
  - [x] Log while the app is closed + a quiet "₹250 saved" note two minutes later
  - [ ] Validate against more real SMS from testers
- [ ] 3. AI layer
- [ ] 4. Insights
- [ ] 5. iPhone path and polish
- [ ] Future: monthly report saved automatically (see build plan)
