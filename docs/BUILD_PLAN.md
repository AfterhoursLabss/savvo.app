# Savvo: Build Plan

> Source of truth: [Build Plan](https://claude.ai/artifact/Qfecrm2sgTuWyyPAm9kuUV) (copied 2026-11-29).
> If the two disagree, update this file and note the change in the commit message.

## Overview

Savvo logs every UPI payment by itself, so the user never has to type an expense again. It reads bank SMS,
categorizes each payment with AI, and only asks the user to tap to confirm or correct. All data stays on the
phone unless the user turns on backup.

**Brand:** Savvo, from "savvy": smart about money. The name always comes with what the app is:
**savvo | UPI expense tracker** (store title "Savvo: UPI Expense Tracker"). Tagline: *Get savvy with your money*
(kept once in `AppStrings`, `lib/core/strings.dart`).
The logo is the rising tick: a coin cut by one line that dips and climbs, read as a check mark (every payment
logged) and a chart going up. It replaced an eye mark in Dec 2026, which people read as the evil eye or being
watched. Palette and graphics are in `branding/` (older boards:
[brand boards](https://claude.ai/artifact/RZ7o5JQJSV5ZxG3q2wc3da)).

**Design principles**

- **One main action per screen.** If a screen needs explaining, it is too busy.
- **Zero typing where possible.** Automation, taps and voice come before forms.
- **iOS conventions everywhere.** Large titles, tab bar, inset grouped lists, bottom sheets, swipe actions and haptics.
- **Calm by default.** Neutral colours, a mint accent, red only for overspending.

**Platform limit:** iPhone apps cannot read SMS. On Android, Savvo reads bank SMS directly. On iPhone, it uses a
Shortcuts automation that forwards bank SMS to the app, which the user sets up once in about a minute with
in-app guidance.

## Tech stack and design system

Build in Flutter with its Cupertino library: iPhone look on both platforms, plus Android, which is the only
platform where the app can read SMS.

| Layer | Choice | Why |
| --- | --- | --- |
| App framework | Flutter (Dart) | One codebase for iPhone and Android |
| UI components | Flutter Cupertino library + cupertino_icons | iOS-style widgets and icons out of the box |
| Font | Figtree for text, Tenor Sans for big numbers and headings (shared with Afterhours Labs); System is an option in Settings | Both are free to bundle (OFL). Figtree has the ₹ sign; Tenor Sans doesn't, so ₹ is always set in Figtree |
| Local database | Drift (SQLite) or Isar | Expenses stay on the phone, works offline |
| SMS (Android) | SMS read permission + a background receiver | Logs payments the moment the SMS arrives |
| SMS (iPhone) | Shortcuts automation + an App Intent in the app | The only way to get SMS text into an iPhone app |
| AI | A hosted LLM API (Claude or Gemini) + on-device speech-to-text | Parsing fallback, categories, quick add, questions |
| Backup (optional) | Firebase Auth + Firestore, or iCloud / Google Drive | Only if the user turns it on |
| Notifications | Local notifications | "₹250 saved" two minutes after a payment (one note for several), an evening question about small payments, and a word at 10 am when a recap comes out. On the phone only: no push service, no server |

**Cupertino components you will use most**

- `SavvoTabBar` for the 4 tabs and the + button: flat, with a thin rule on top
- `CupertinoSliverNavigationBar` for large titles that shrink on scroll
- `RuledSection` (thin rules, no cards) and `CupertinoListTile` for lists and Settings
- `SavvoSheet` (shown with `showCupertinoModalPopup`) for every popup: questions, amounts, notes, wheels, Quick add
- `CupertinoSegmentedControl` for Week / Month / Year
- `CupertinoSearchTextField`, `CupertinoSwitch`, `CupertinoContextMenu`
- `HapticFeedback` on save and swipe

**Design system**

| Element | Rule |
| --- | --- |
| Accent colour | Mint #A8E6CF for the brand, icon and highlights; Deep Mint #17785A for text and buttons (pastel text on white is too faint to read) |
| Category colours | The icon's own colour in lists; pastel tiles where you pick one: Peach #FFD6BA food, Lavender #CDB4F6 shopping, Sky #BFE3FF travel, Butter #FFF1B8 bills |
| Ink | #1C1C1E for text and the dark app icon; #6C6C70 for secondary text |
| Logo and app icon | Rising tick: mint (white on the icon) over Deep Mint, on a mint iOS squircle; dark variant dark green over mint on Ink. Wordmark "savvo" in lowercase Tenor Sans, with "UPI expense tracker" beside it after a thin rule (`SavvoWordmark`) |
| Voice | Calm, friendly, short. Never scolds: "You're ₹800 over on food", not "You overspent!" |
| Meaning colours | Red = overspent. Orange = close to budget. Green = on track. |
| Backgrounds | One page colour everywhere: white, or deep forest #0B1A14 in dark mode. Rules and space separate things, not cards *(changed Dec 2026)* |
| Illustration | One flat city. Home's skyline: a building per day, a window per payment, sun or moon. "Savvo noticed": shops, a water tank, scaffolding, bricks, all to scale from real figures; peach = heads up, mint = good news, butter = tip, lavender = fun fact |
| Shared cards | 1080 × 1920, flat colour, one object each (bill, ticket, plate, postcard, film poster), Savvo's logo, Play link and code along the bottom |
| Loading screen | The logo rises like the sun over the user's own month, then settles into Home. Settings ends with the same scene |
| Text sizes | Large title 34, title 22, body 17, secondary 15, caption 13 |
| Spacing | 8-point grid: 8, 16, 24, 32. Side margin 16 or 20. |
| Tap targets | At least 44 × 44 points |
| Corners | Sheets 16, fields 10; buttons fully rounded |
| Numbers | The amount is always the biggest thing on screen, with a small raised ₹; everything else is quiet grey |
| Accessibility | Dynamic Type, VoiceOver labels, light and dark mode |

## How it works, screens and AI

The whole app works around one loop: an SMS arrives, the payment is logged and categorized within seconds, and
the user only taps if something is wrong.

**How a payment gets logged**

1. Bank sends "Rs 250 debited … UPI Ref …" SMS.
2. Android: the app reads it directly. iPhone: the Shortcuts automation forwards it to the app.
3. Quick rules pull out amount, payee, date and debit/credit. If the rules fail, the AI parser handles it
   (account numbers masked first).
4. The app assigns a category from the payee name, using the user's past corrections.
5. Two minutes later, a quiet notification: "₹250 saved", "Swiggy · Food. Tap to change." More payments in that time
   restart the wait and share one note: "3 payments saved".
6. Duplicates (same amount, payee and time) are merged automatically.
7. Money in vs out: one rule (`countsAsSpend` / `countsAsIncome`) feeds every total on Home, Activity,
   Insights and Export. A debit and credit of the same money (own-account transfer, reversal) are both kept
   but marked "Not counted" automatically. The user never sets direction by hand: rows show a red ↗ for
   money out and a green ↙ for money in.
   Credit-card bill receipts are ignored (the bank debit already counts). Cash withdrawals are named
   "Cash withdrawal", never the ATM's address.
8. Billers' "your payment … was successful" receipts (Vi, Airtel, Jio) count as money out under Bills, because
   the bank may not text about AutoPay or card charges; when the bank's debit for the same amount arrives
   within 2 days, only the bank's is kept. Other non-bank messages must mention the user's bank account or
   card to count, and money "credited to" a biller is never money in. An SMS delivered twice is logged once.
9. Money month: the user can start months on their salary day (1st–28th). Home, budget, income, nudges,
   Insights' Month and Export's This/Last month all follow it; Export also has custom dates.
10. Small payments with no SMS (banks skip them, e.g. HDFC under ₹100; UPI Lite): on Android Savvo also
    reads payment app alerts once the user allows Notification access, only from: Google Pay, PhonePe, Paytm, BHIM, Amazon Pay, MobiKwik, Freecharge, CRED, super.money, Navi and the HDFC, SBI (YONO, BHIM SBI Pay), ICICI, Axis, Kotak and IDFC FIRST bank apps
    (the list in `lib/features/notifications/payment_apps.dart`; keep this line in step with it). A payment seen as both an SMS and an alert is logged once (same UPI reference, or
    same amount and direction within 3 minutes, or up to 2 days for a credit card bill payment, which settles late; names may differ, since the app uses the contact's name and
    the bank the UPI id, and a look-alike name only picks between two candidates); the bank's values win and the app's
    payee fills in a missing name. A "Self transfer" alert, and the bank credit it
    caused on the user's other account, are left out of totals. When a bank SMS balance drops more than the logged payments explain,
    Home asks "A ₹40 payment we missed?" and says why: add as expense, it was cash, or ignore. Never added
    automatically, and only for gaps after bank SMS was turned on (the first import's older months are not checked).
    Money sent with Google Pay or PhonePe gets no alert at all: with Usage access (Android, optional), Savvo
    sees when an allowlisted payment app was open (times only, never the screen) and, when nothing was logged
    from 2 minutes before to 10 minutes after, Home asks "Did you pay with Google Pay?", one visit at a time with
    its time and "1 of 3" when more wait (reopening within 3 minutes is one visit): Add (Quick add at that time,
    the app recorded) or No. An answer covers only what came before it: opening the app again, even a minute
    later, is asked about on its own. Checked when Savvo opens, never in the background.
11. XP and badges are saved on the phone and never go down (tour, quests, badges, and 20 XP for the first card shared each day, which no unlock needs); Home shows the total at the top.
    XP opens features at milestones, claimed with a tap and a full-screen celebration (XP is never spent):
    Monthly budget 60, Your own categories 140, Payday month 200, Insights history (Week/Year, earlier
    periods) 260. The last stays within the 270 XP anyone gets from the tour, quests and Money Master, so
    everything opens in the first sessions. Logging, Quick add, Home, Activity, alerts, appearance and text
    style are always free. People who updated keep a budget, payday or categories they had already set. The
    getting-started list can't be closed until every quest is done.

**Tabs and screens**

| Tab | Screen | What it shows | Key iOS elements |
| --- | --- | --- | --- |
| Home | Dashboard | This month's total over a skyline with a building per day (drag across to look at any day), what's left of the budget and of the monthly income (can go below zero), payments that need a category, money in, then "Savvo noticed" cards to swipe through, each with a small city scene drawn from its own figures (rule-based on device) and a share button, 5 latest payments by day | Drag with haptics, swipe, list tiles |
| Home | Quick add (+ button) | One field: type or speak "200 petrol"; Paid / Received switch; Today / Yesterday / pick a date; AI fills amount and category | Bottom sheet, mic button, date wheel, haptic on save |
| Activity | Transactions | Payments grouped by day (out and in per day), search, filter by category and by money out / money in | Search field, segmented control, swipe left = change category, swipe right = delete |
| Activity | Transaction detail | Amount, payee with direction arrow, category, note, where it came from (bank SMS, app alert or both), original SMS and alert text | Ruled list, context menu |
| Insights | Reports | Week / Month / Year spend by category, AI summary in two sentences | Segmented control, bar chart |
| Insights | Ask | "How much on food in November?" with the answer and matching payments | Chat-style sheet, suggested questions |
| Insights | Recaps | Every past week, month and year as a picture made from the user's own payments. Weeks take turns between eight objects (bill, scorecard, train ticket, newspaper, cinema ticket, plate, mixtape, weather) and seven palettes, so none repeats for 56 weeks; twelve postcards; a yearly film poster from 15 Dec. Home mentions a new one until it's opened *(added Dec 2026)* | Grid, segmented control |
| Anywhere | Share | A recap or a "Savvo noticed" card as others will see it. Amounts off unless switched on. Straight to WhatsApp, Instagram, X or Facebook, any other app, or saved as an image; carries the Play link and a code that opens it | Switch, share sheet |
| Settings | Settings | Monthly income, month starts on (salary day), budgets, permissions, categories, banks detected, scan bank SMS, notifications (saved payments, evening reminder, new recaps), iPhone Shortcut setup, usage stats, export to Excel/PDF, backup | Ruled list, switches |
| (from Settings) | Permissions | Every permission in one place (bank SMS, payment app alerts, money you send, notifications): what it's for, on or off, and where to change it. Settings shows only "3 of 4 on", so explanations stay off the main list | Ruled list, privacy note |
| (first run) | Onboarding | 4–6 screens: what it does, privacy + turn on bank SMS, (Android) payment app alerts, (Android) usage access, monthly income (optional); the budget is an XP unlock (suggested at 70% of income when opened) | Page dots, one big button per screen |
| (first run) | Product tour | Gamified spotlight tour over Home and the tab bar (+20 XP a step, "Sharp Eye" badge), then a "Getting started" quests on Home (Level 2 / "Money Master" badge). Replay from Settings → Help | Dim overlay with spotlight, XP bar, confetti once |

**Permissions sheet** *(added Dec 2026)*

When bank SMS, payment app alerts or usage access is off, opening Savvo shows a sheet with what each one does,
how it improves tracking, and the privacy promise, with a Turn on button for each and "Not now". Only what's
off is listed. At most once a day, never during the tour, and not on the day onboarding explained them.

**Updates** *(added Dec 2026)*

Everyone runs the newest version: at launch and on coming back, Savvo opens Google Play's full-screen update
window when there is one. Closing it leaves an "Update Savvo to continue" screen until it's updated. If Play
can't be reached or the update fails, the app opens as usual. Works only for installs from Google Play.

**Usage stats** *(added Dec 2026)*

Firebase Analytics records which tabs are opened and five feature events (onboarding done, SMS turned on,
Quick add, XP unlock claimed, export), so we can see what people use. Never SMS text, payees, amounts or
anything typed; no advertising ID. On by default, with a "Share usage stats" switch in Settings > Data; debug
builds never send. This needs the internet permission, so the app, store listing and website now say "your
SMS and payments never leave your phone" rather than "no internet permission".

**Where AI is used**

| Feature | What it does | Runs where |
| --- | --- | --- |
| SMS parsing fallback | Reads bank formats the rules don't know | API, account numbers removed |
| Auto-categorize | Payee name to category; learns from corrections | Phone first, API for unknown payees |
| Quick add | "doodh wale ko 600 diye" becomes ₹600, Milk, today | On-device speech-to-text + API |
| Ask | Answers spending questions | API, sends only totals and categories |
| Smart alerts | Unusual debit, duplicate charge, forgotten subscription, budget forecast | Phone |
| Monthly summary | Two plain sentences on what changed | API |

## Build order, costs and next steps

A working first version takes about 8 weeks for one developer learning Flutter along the way (rough estimate).
Launch only after 10 friends have used it daily for two weeks.

**Build order**

1. **Core without AI (weeks 1–2):** local database, manual add, transaction list, home dashboard, design system.
2. **SMS on Android (weeks 3–4):** read bank SMS, rule-based parsing for your own banks, duplicate merging, notifications.
3. **AI layer (week 5):** parsing fallback, auto-categorization, quick add by text and voice.
4. **Insights (week 6):** reports, budgets, monthly summary, Ask.
5. **iPhone path and polish (weeks 7–8):** Shortcuts setup guide, export, onboarding, dark mode check, test with 10 friends.

**Future: monthly report, saved automatically**

On the 1st of each month Savvo builds last month's report (the same Excel or PDF as Settings → Export) and
saves it without the user doing anything: a quiet notification says "Your November report is ready", and
tapping it opens the file.

- Settings toggle: **Monthly report** on/off, format (Excel or PDF), and where to save (Downloads on
  Android, Files on iPhone, or a folder the user picks).
- Runs on the device in the background (Android WorkManager, iOS background tasks); nothing is uploaded.
- If the phone was off on the 1st, it catches up the next time the app runs and never skips a month.
- Keeps the last 12 reports; older ones are deleted unless the user moved them.

**Future: Savvo Pass (paid export) and opt-in backup** *(planned Dec 2026, not built)*

The order all income sources come in (grants, tip jar, Founder lifetime pass, Savvo Pass) is in
[MONETIZATION_ROADMAP.md](MONETIZATION_ROADMAP.md).

Everything that logs, sorts and explains money stays free. XP unlocks the deeper features (see rule 11).
The one paid thing is unlimited export, sold as a one-time pass, not a renewing subscription.

*The plans.* One product family, **Savvo Pass**, with three passes:

| Pass | Lasts | Price | Per month | Label on the card | Badge in the app | Play base plan id |
| --- | --- | --- | --- | --- | --- | --- |
| Quarter Pass | 3 months | ₹199 | ₹66 | Try it | Mint ring, "3M" | `quarter` |
| Half-year Pass | 6 months | ₹349 | ₹58 | Most popular | Deep Mint ring, "6M" | `half-year` |
| Year Pass | 12 months | ₹699 → suggest **₹599** | ₹58 → ₹50 | Best value | Forest ring with a butter star, "1Y" | `year` |

- **Pricing check:** at ₹699 the Year Pass costs the same per month as two Half-year Passes (2 × ₹349 = ₹698), so
  nobody has a reason to pick it. ₹599 makes it clearly the best value (25% less per month than the Quarter
  Pass); or keep ₹699 and raise the Half-year Pass to ₹379.
- While a pass is active, Settings shows its badge and "Savvo Pass · Year · until 10 Dec 2027"; Export has no
  limits. When it ends, Export goes back to the free allowance and nothing else changes. Buying again before
  the end adds the new time on top.
- Free allowance (to decide): suggestion is this month's report as PDF, once a month; everything else
  (Excel, custom dates, unlimited exports) needs a pass.

*Google Play payments: answers.*

- **Must we use Google Play Billing?** Yes. Selling a digital feature (unlocked export) inside an app from the
  Play Store must go through Play Billing. In India, User Choice Billing also allows an extra option such as
  UPI through a payment gateway at a slightly lower Google fee, but Play Billing must still be offered. Start
  with Play Billing only.
- **Which product type?** Play's *prepaid plans*: a subscription product whose base plans are "prepaid", a
  fixed time with no auto-renewal, which the buyer can extend. This is exactly "pay once for 3, 6 or 12
  months", and Google tracks when it ends. One product `savvo_pass` with the three base plans above.
- **Google's fee:** 15% for subscriptions, prepaid plans included. Google collects and pays GST for buyers in
  India. Check the current terms before launch.
- **What we need to do:**
  1. Play Console: set up a payments profile (merchant account, bank account, PAN, GST if registered).
  2. Create `savvo_pass` with the three prepaid base plans and their ₹ prices.
  3. Add Play Billing to the app with the Flutter `in_app_purchase` package (a new package: record why in
     `ARCHITECTURE.md`). Show the passes in Export and Settings, buy, then **acknowledge each purchase within
     3 days** or Google refunds it.
  4. Verify purchases. Savvo has no server, so either check them on the phone (simpler, easier to
     bypass) or add one small function that asks the Google Play Developer API (safer, and it receives
     Google's purchase notifications). Decide before launch.
  5. Restore: after a reinstall or on a new phone, ask Play for the account's purchases; the pass comes back
     automatically. Google, not our backup, is the record of who paid.
  6. Test with license testers on an internal testing track (purchases only work for an app uploaded to Play).
  7. Update the privacy policy and the Play Data safety form; refunds go through Google Play.
  8. iPhone later: the same passes through Apple's in-app purchase.

*Opt-in backup.*

- **Where:** the user's own Google Drive, in the hidden app-data folder that only Savvo can read. No Savvo
  server, so "nothing leaves your phone unless you choose to" stays true. Needs Google sign-in for that one
  Drive permission.
- **Encrypted on the phone first** with a passphrase the user picks, so Google can't read it either. Losing
  the passphrase means the backup can't be restored; say so plainly.
- **What's in it:** payments (with their SMS and alert texts, account numbers already masked), categories and
  learned payee rules, income, budget, payday, and XP, badges and unlocked features. The pass is *not* taken
  from the backup: Google Play restores it (see above), so a backup can't fake one.
- **When:** "Back up now" in Settings → Data, plus an automatic backup once a day when charging on Wi-Fi. Keep
  the last 7.
- **Restore:** onboarding offers "Restore from backup" on a new phone: sign in, passphrase, done.
- **Why not our own database (e.g. Firebase):** it would put everyone's payments on our server and break the
  privacy promise. Only consider it, with end-to-end encryption, if sync between Android and iPhone is wanted.

*Open questions for you:* final Year Pass price; what the free export allowance is; on-phone vs server
purchase checks; whether backup is free (suggested: yes, it protects people's data) or part of the pass.

**Future: in-app ads** *(planned Dec 2026, not built; decision: no ads for now)*

*How ads would work.* Google AdMob, which works with an individual account:

1. Create an AdMob account (bank account, PAN and tax info as an individual), add the app, and link it once it
   is on the Play Store.
2. Host `app-ads.txt` at the root of the website (savvo.web) so networks can verify the seller.
3. Create ad units: banner, interstitial, rewarded, native or app open.
4. Add the `google_mobile_ads` Flutter package (a new package: record why in `ARCHITECTURE.md`) and Google's
   consent tool (UMP).
5. Update the Play Data safety form (the ad SDK collects the advertising ID and device data), mark the listing
   "contains ads", and update the privacy policy.
6. AdMob pays monthly once earnings pass its payment threshold. Other networks (Meta Audience Network,
   AppLovin, Unity, InMobi) can be added later through mediation.

*Why not now.*

- Ads break the promise: an ad SDK sends device identifiers and usage data to ad networks, so "nothing leaves
  your phone" and "no trackers" (app, website, FAQ, `llms.txt`) would no longer be true.
- Trust: people give Savvo their bank SMS; loan or betting ads next to their spending look bad.
- Google forbids using SMS-derived data for ads; nothing from SMS may ever reach an ad SDK.
- Earnings are low early: ad rates in India are among the lowest, so a few hundred users earn little from
  banners. One Quarter Pass (₹199) is worth a very large number of banner views.

*Decision.* No ads; "no ads, no trackers" is a selling point and Savvo Pass is the income. If ads are ever
added, only like this:

- **Opt-in rewarded ads only**, e.g. "Watch a short ad to export this report once" for people without a pass.
  No banners, interstitials or app-open ads.
- **Never** on Home, Activity, Insights or any screen showing the user's money.
- **Non-personalized ads only**, and block loans, gambling, crypto and similar categories in AdMob.
- **Load the ad SDK only when someone taps that button**, so the rest of the app stays tracker-free, and say
  so plainly in the privacy policy and on the website.

**Backups:** the phone's automatic backups (Android Auto Backup to Google Drive, device-to-device transfer,
iCloud backup) are turned off for Savvo, so payments never leave the phone silently. Savvo's own Backup
(Settings → Data, opt-in) will be the only way to move history to a new phone; until then, Export keeps a copy.

**Play Store note:** Google only allows SMS access for certain uses and asks apps to fill in a Permissions
Declaration Form. Check the current rules for SMS-based money management before publishing, and keep a manual
mode so the app still works if SMS access is declined. Notification access (payment app alerts) also needs a
clear in-app explanation (the onboarding step and the sheet on the Permissions page) that matches the core purpose, expense
tracking, and must be listed in the privacy policy: which apps are read (the full list above), that only payment alerts are kept,
and that nothing leaves the phone. Usage access (`PACKAGE_USAGE_STATS`) needs the same: only when allowlisted
payment apps were open is read, to ask about payments, never what was on screen, and nothing leaves the phone.

**Home screen widget (Android):** Home's sky with what was spent this month, the month as a skyline (one building a
day, one window a payment) and a street with Food, Auto, Groceries and Other. Those open Quick add with the category
picked, so only the amount is left to type; the sky opens Savvo. The eye next to the month hides the amount: the
buildings stay, since they only compare days. Made narrow, it shows today, the last seven days and one Add button. It
follows the phone's light or dark mode and changes by itself: when a payment is saved, also from a bank SMS while Savvo
is closed, and at midnight. Settings → Payments → Home screen widget adds it in one tap (the phone asks); on phones
that can't, it says how to do it by hand. An iPhone widget needs a WidgetKit extension (later).

**Running costs (approximate; check current pricing)**

| Item | Cost | Needed for |
| --- | --- | --- |
| Apple Developer Program | US$99 per year | App Store and TestFlight |
| Google Play developer account | US$25 one-time | Play Store |
| AI API | Pay per use; small at test scale | Parsing, categories, quick add, Ask |
| Firebase (only if backup is on) | Free tier at the start | Backup and login |

**Next steps this week**

- [ ] Install Flutter and build a "hello world" with `CupertinoTabScaffold` and 4 empty tabs
- [ ] Collect 20 real bank SMS from your phone and friends' phones (remove account numbers) to test parsing
- [ ] Sketch the Home and Quick add screens on paper
- [ ] Ask 5 people how they track expenses now and what they miss
