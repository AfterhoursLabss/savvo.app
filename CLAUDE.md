# CLAUDE.md

Rules for anyone (human or AI) changing this repo. Read this first, then `docs/BUILD_PLAN.md` for the product and
`docs/ARCHITECTURE.md` for where code lives.

## What Savvo is

A Flutter app (iOS + Android) that logs UPI payments from bank SMS, categorizes them, and asks the user only to
confirm or correct. Offline-first, privacy-first. Tagline: *Get savvy with your money*.

## Commands

```sh
flutter pub get
flutter analyze        # must report "No issues found!" before every commit
flutter test           # must pass before every commit
dart format lib test   # format before committing
dart run build_runner build --delete-conflicting-outputs   # after changing the database schema
flutter run
```

## Git rules

- **One logical change per commit.** Project setup, the design system, each new screen, each new service,
  each docs update: separate commits. Never bundle unrelated work.
- Commit subjects are plain words, never `feat:`, `fix:`, `chore:`, `docs:`…: "add the evening reminder". Imperative,
  lowercase, ≤ 72 chars. Add a short body when the "why" is not obvious. A version change starts with the app version,
  then what's in it: "App 1.0.2: new widget and calmer popups".
- **No `Co-Authored-By` trailers or any AI attribution** in commit messages or PR bodies.
- Never commit secrets: API keys go in `--dart-define` / a gitignored `.env`, never in source.
- Never commit real bank SMS. Test fixtures must be anonymised (fake account numbers, fake names).
- `flutter analyze` and `flutter test` must pass on every commit.

## UI rules

- **Cupertino only.** Import `package:flutter/cupertino.dart`. Do not import `material.dart` or use Material
  widgets (`Scaffold`, `ElevatedButton`, `Card`…). `uses-material-design` is off.
- **Never hard-code colours, sizes, spacing or radii in screens.** Use the tokens in `lib/core/theme/`:
  `SavvoColors`, `SavvoText`, `SavvoSpacing`, `SavvoRadius`, `SavvoGlass`. Add a token there if one is missing.
- **No boxes.** Things are separated by a `Rule` and space, on the page's one background: `RuledSection` for
  lists (never `CupertinoListSection.insetGrouped`), `HomeBlock` for something on Home that asks for an answer.
  The one exception is "Savvo noticed", whose cards are illustrated. A fill (`SavvoColors.card`) is only for
  what you press or type in: chips, fields, segmented controls.
- Text fields take `savvoFieldDecoration`; segmented controls `SavvoColors.card` and `SavvoColors.thumb`.
- Brand assets (logo, icons, cover, poster) live in `branding/` and are rendered by `branding/render.sh`;
  app icons come from those exports via `tool/make_icons.sh`. Never hand-edit generated PNGs.
- Colours that must adapt to dark mode use `CupertinoDynamicColor`. Plain `Text` and `BoxDecoration` do
  **not** resolve them: use `SavvoText.x.resolve(context)` for text styles (after any `copyWith`) and
  `CupertinoDynamicColor.resolve(color, context)` for paints and decorations. Check every new screen in dark mode.
- Illustrations are one flat city: Home's skyline (`MonthSkyline`, colours from the `SavvoColors` sky tokens) and
  the "Savvo noticed" scenes (`NudgeScenePainter`, colours from `SavvoScene`, one palette per kind). The picture is
  the number: everything is drawn to scale from real figures, never decoration that suggests a number that isn't
  there. No gradients, patterns, coloured side borders or emoji.
- Recaps and shared cards are `ShareCard`s: drawn with `FlatPen` on 360 × 640 in fixed colours, the same whatever the
  theme or text size, above the footer (`ShareCard.floor`) that carries the logo, `AppStrings.playUrl` and its code.
  A new weekly design goes in `WeeklyDesigns.all`; keep the number of designs and palettes without a common factor, so
  weeks don't repeat (a test checks it). Every figure on a card is real; look at it with few, many and huge payments.
- The Android home screen widget is painted in Kotlin (`WidgetArt.kt`) from `widgetSnapshot`, so it works while Savvo is
  closed. Change Home's sky colours or skyline → change it there too (a test compares the colours). Hidden amounts are
  never drawn or read out.
- Mint `#A8E6CF` is for fills/highlights only. Text and buttons on light backgrounds use Deep Mint `#17785A`.
- Red only for overspending and the money-out arrow. Orange = close to budget. Green = on track.
- Money direction: in a list, money out is the plain amount and money in is green with `FlowArrow` ↙ and a +.
  Where the direction itself is the point (filters, a payment's page), `FlowArrow` marks both: red ↗ out, green ↙ in.
- Savvo decides paid vs received (and own-account transfers) from the SMS itself. Never add controls that
  make the user set direction or "count in totals" by hand; fix the parser instead.
- The amount is always the largest thing on a screen, set with `RupeeFigure`. Everything else is quiet grey.
- One main action per screen. Tap targets ≥ 44 × 44. 8-point spacing grid. Side margin 16 or 20.
- Every tappable icon without a text label gets a `Semantics` label.
- Main action buttons use `SavvoButton` (never `CupertinoButton.filled`): its disabled and loading states
  stay readable. Disabled buttons should say what's missing ("Add an amount to save"). Waiting states use
  `DotsLoader`, not `CupertinoActivityIndicator`.
- Every popup is a `SavvoSheet` (lib/widgets/savvo_sheet.dart), never a `CupertinoAlertDialog` or a bare panel: `askSheet`
  for a question, `showAmountSheet` for an amount, `showWheelSheet` for a wheel. The heading says what it's about, the
  main button is a `SavvoButton`, the way out a `SheetTextButton`. Closing it any other way changes nothing.
- Money totals (spent, received, net) only through `Transaction.countsAsSpend` / `countsAsIncome` (they
  leave out "not counted" payments), never by checking `isDebit` alone, so Home, Activity, Insights and
  Export always agree. "This month" everywhere means the user's money month: `SettingsStore.cycle`
  (`MonthCycle`, from their salary day). Never compute a month with `DateTime(y, m)` in a screen.
- Format money only with `formatRupees()` from `lib/core/format/currency.dart` (Indian grouping: ₹1,25,000).
- Copy voice: calm, friendly, short, never scolds. "You're ₹800 over on food", not "You overspent!".
- Never wrap the tab content in a bottom bar that isn't `SavvoTabBar`; end every tab's `slivers` with
  `SliverBottomInset()` so the last row clears the bar.

## Motion and interaction rules

- Everything the user touches responds: tappable cards/chips use `Pressable` (spring scale + light haptic);
  Cupertino buttons and list tiles already have their own feedback.
- Amounts that change on screen use `AnimatedRupees` or `RupeeFigure` (both count to the new value). Bars and
  progress animate with `TweenAnimationBuilder`; lists and cards enter with `FadeSlideIn` (staggered by index).
- Destructive actions are instant with **Undo** (`showToast(..., actionLabel: 'Undo')`), not confirm
  dialogs. Confirmations after saves use the same toast.
- Haptics: `selectionClick` for picking/scrubbing, `lightImpact` for taps, `mediumImpact` for save/delete.
- Durations 150–450 ms; curves `easeOutCubic` (move), `easeOutBack`/`elasticOut` (playful pops) sparingly.
- Theme changes go through `ThemeReveal.of(context).run(...)` (circular reveal), never set directly from UI.
- Keep it calm: one moving thing at a time per area, no looping animations (the logo only moves when tapped or at launch).
- The name never appears alone in product UI: use `SavvoWordmark` ("savvo | UPI expense tracker").
  The name and tagline come from `AppStrings` (lib/core/strings.dart), never typed again in a screen.
- Features locked behind XP are listed in `unlockCatalog` (lib/features/unlocks/unlocks.dart) and gated
  with `whenUnlocked` / `isUnlocked`. The last milestone must stay within `guaranteedXp` (a test checks it),
  which leaves out the XP for sharing (once a day): nobody has to share anything to open a feature,
  and core logging, privacy controls and accuracy features are never locked.
- Tour targets are marked with `TourKeys` (lib/features/tour/tour_keys.dart). If you move or remove a
  spotlighted widget, keep its key on it or update `defaultTourSteps`.
- Savvo's own notifications go through `Reminders` (lib/features/reminders): one channel per kind, never instant, never
  retried, no exact alarms, no push service. Permission is asked only in onboarding or when the user turns one on.
  Copy says "spent" or "added", never "saved" (it sounds
  like money kept), "detected", "tracked" or "we saw". Channel ids never change. Each kind is a `ReminderKind`
  with its own switch in Settings. A recap is only mentioned when it's sure to be there, and never with an amount.
- New Home nudges go in `NudgeEngine` with a test, and give a `NudgePicture` made from the same figures as the
  words (reuse a scene before drawing a new one); rules must skip themselves when data is too thin to
  say something true, and the copy stays friendly (no scolding).

## Code rules

- Feature-first layout (see `docs/ARCHITECTURE.md`). A screen lives in `lib/features/<feature>/`.
  Shared widgets go in `lib/widgets/` only once two features use them.
- Screens read and write data only through `TransactionStore` (via `AppScope.of(context)`) and
  `SettingsStore` (via `SettingsScope.of(context)`), never by touching a repository or `SharedPreferences`
  directly. Use `.read(context)` inside callbacks, `.of(context)` in `build`.
- Models are immutable: `final` fields, `const` constructors, `copyWith` for changes.
- **Document every public class, function and field with `///` doc comments.** The `public_member_api_docs`
  lint enforces this. Say what it does and anything surprising, not how.
- Prefer no new packages. If one is needed, say why in the commit body and update the stack table in
  `docs/ARCHITECTURE.md`.
- Pure logic (parsing, formatting, categorizing, totals) gets unit tests in `test/` mirroring `lib/`.
- Database: never edit an existing migration step; bump `schemaVersion` and add one. Enum values are stored
  by name, so never rename them. Regenerate `database.g.dart` with build_runner and commit it.
- Categories are data (`Category`, looked up by id via `Category.byId`). Never rename a built-in id. All
  automatic categorisation goes through `Categorizer` (lib/data/categorize.dart); add merchants there with a test.
  User corrections go through `TransactionStore.setCategory` (learns the payee) via `applyCategory`.
- Fonts: the app font comes from the theme (`buildSavvoTheme(fontFamily:)`). Never set `fontFamily` in a
  screen; SavvoText styles inherit it, so both the Savvo (Figtree) and System choices keep working.
- Big numbers and headings (`amountHero`, `largeTitle`, `statement`, `title`) are Tenor Sans: one weight, so never
  add a `fontWeight` to them, and always `.resolve(context)`, which swaps in the phone's font for System. Tenor Sans
  has no ₹: set big amounts with `RupeeFigure`. The wordmark is Tenor Sans too.
- Pages pushed inside a tab (detail screens) automatically hide the tab bar; don't add their own
  bottom bars, and use `SafeArea` for the bottom edge.

## Privacy rules (non-negotiable)

- Data stays on the device by default. OS backups are off on purpose: Android `allowBackup="false"` +
  `data_extraction_rules.xml` (no Google Drive backup, no device-to-device transfer) and iOS marks the
  Documents folder (savvo.sqlite) excluded from iCloud. Don't re-enable them; Savvo's own opt-in backup is
  the only allowed way data leaves the phone.
- Nothing leaves the phone unless the user enabled backup or the feature
  is listed under "Where AI is used" in the build plan. The one exception is anonymous usage stats
  (`Analytics`, lib/core/analytics.dart, Firebase): only tab names and the `AnalyticsEvent` names with short
  labels, never SMS text, payees, amounts, account numbers or anything typed. Users can turn it off in
  Settings. No advertising ID (`AD_ID` and ad-services permissions stay removed in the manifest).
- `android/app/google-services.json` is git-ignored (it holds an API key); never commit it.
- Shared cards leave the phone only when the user taps an app, Share or Save. Amounts are off every time and turned on
  per card; never payees (food delivery apps by name are the one exception), notes or accounts. `Nudge.share` never has
  an amount. Usage stats learn only the kind of card.
- Before any text goes to an AI API, mask account/card numbers and strip anything not needed for the task.
- Ask sends only totals and categories, never raw SMS.
- Never log raw SMS or amounts to the console in release builds.
- SMS: only business senders (IDs containing letters) may be read; never read or store personal SMS.
  New parser rules need a test with a made-up example of that bank's format first.
- Bank SMS while Savvo is closed: `BankSmsReceiver.kt` only starts the two-minute wait. It never stores, logs or passes
  on a message; the background task reads the inbox itself, with the same business-sender rule.
- Notifications: only apps in `paymentApps` / `PAYMENT_APPS` (keep both lists in sync) are read, and only
  alerts mentioning an amount are queued; never add chat or social apps. Alerts that aren't payments are
  dropped, never stored. New formats need a made-up test in `notification_parser_test.dart` first.
- Usage access: only when `PAYMENT_APPS` were open (start/end times) is read, never other apps or what was on
  screen, and nothing is stored beyond the user's "No" answers.
- Balance gaps and "Did you pay with …?" cards never create payments on their own; the user always chooses.

## Keeping docs current

- Changing product scope, screens, or the design system → update `docs/BUILD_PLAN.md` in the same commit
  (or a separate docs commit right after) and note what changed.
- Adding a folder, layer, or package → update `docs/ARCHITECTURE.md`.
- Finishing a build-order milestone → tick it in the "Status" section of `docs/ARCHITECTURE.md`.
