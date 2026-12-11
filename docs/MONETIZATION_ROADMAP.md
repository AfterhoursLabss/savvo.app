# Savvo: Monetization Roadmap

> Planned December 2026. Nothing here is built yet except XP unlocks. Details of Savvo Pass, Google Play
> Billing, backup and ads live in [BUILD_PLAN.md](BUILD_PLAN.md) (the "Future" sections); this file is the
> order we do them in and why.

Savvo stays free at its core and earns only from people who choose to pay: open-source grants and sponsors
first, then a tip jar and a Founder lifetime pass, then Savvo Pass. No ads, no referral fees, no data sales.

## Principles

- **Free core, always.** Logging from bank SMS and app alerts, Quick add, Home, Activity, privacy controls and
  accuracy features are never locked or paid.
- **XP teaches, money upgrades.** XP unlocks (Monthly budget 60, Your own categories 140, Payday month 200,
  Insights history 260) stay free. Paid tiers sell what costs money to run or what power users want.
- **Privacy is the product.** "Nothing leaves your phone" and "no trackers" stay true; every income source
  below keeps them true.
- **Pay once, not forever.** Indian users prefer one-time payments, so paid tiers are passes and a lifetime
  option, not auto-renewing subscriptions.

## Roadmap at a glance

| Phase | Starts when | What ships | Income |
| --- | --- | --- | --- |
| 1. Launch free | Now | Play Store launch: free core + XP unlocks | Open-source grants, GitHub Sponsors |
| 2. First income | Launch is stable and people use it daily | Tip jar, Founder lifetime pass, first paid features | Tips, lifetime passes |
| 3. Savvo Pass | AI features and automatic monthly reports ship | Quarter, Half-year and Year passes | Pass sales |
| 4. Later | Savvo has a reputation | A private, white-label version for a bank or company | Business deals |

## Phase 1: Launch free

Ship to the Play Store with everything free, grow real daily users and apply for open-source funding.

- [ ] Launch the core app with XP unlocks (all reachable within the first 270 XP).
- [ ] Apply to **FLOSS/fund** (Zerodha's yearly grants for open-source projects).
- [ ] Apply to **FOSS United** grants.
- [ ] Turn on **GitHub Sponsors** (or Open Collective) and link it from savvo.web and the README. Outside the
      app, so no Play Billing is needed.

Check each programme's current terms before applying.

## Phase 2: First income

Two simple purchases through Google Play Billing, plus the first paid features.

| Product | Price | Type | What the buyer gets |
| --- | --- | --- | --- |
| Tip jar ("Buy the developer a chai") | ₹49 / ₹99 / ₹199 | Repeatable (consumable) purchase | A thank-you, nothing locked |
| Founder lifetime pass | about ₹999 | One-time purchase, limited time or number | Every Savvo Pass feature, forever |

- A lifetime option suits privacy and open-source apps and brings money in early, when it matters most.
- Cap it (for example the first 500 buyers, or until Phase 3 starts) so it doesn't undercut Savvo Pass later.

## Phase 3: Savvo Pass

The main income: one-time passes for a fixed time, sold as Play's prepaid plans.

| Pass | Lasts | Price | Per month | Label | Badge |
| --- | --- | --- | --- | --- | --- |
| Quarter Pass | 3 months | ₹199 | ₹66 | Try it | Mint "3M" |
| Half-year Pass | 6 months | ₹349 | ₹58 | Most popular | Deep Mint "6M" |
| Year Pass | 12 months | ₹699 → suggest ₹599 | ₹58 → ₹50 | Best value | Forest with a star, "1Y" |

At ₹699 the Year Pass costs the same per month as two Half-year Passes (2 × ₹349 = ₹698), so nobody has a
reason to pick it; ₹599, or a ₹379 Half-year Pass, fixes that.

**What the Pass includes** (more than export, so it's worth paying for):

- **AI features from the roadmap:** voice Quick add, Ask ("how much on food in November?") and the AI monthly
  summary. They cost API fees per use, so it's fair and easy to explain that they're paid.
- **Reports:** the automatic monthly report, unlimited Excel/PDF exports and custom date ranges.
- **Power features:** budgets per category, a subscriptions tracker, tags, splitting a payment with friends,
  several income sources, year-over-year Insights.
- **Extras:** app icons, colour themes, more home-screen widgets.

Setup (prepaid plans, Google's 15% fee, acknowledging purchases, verification, restore, testing) is in
[BUILD_PLAN.md](BUILD_PLAN.md) under "Future: Savvo Pass".

## Phase 4: Later

A private, white-label version for a bank or company that wants an expense tracker for its staff, keeping
the same on-device privacy. Only worth pursuing once Savvo has a reputation.

## What we won't do

- **Ads.** They break "no trackers" and earn little in India early on. If ever added: opt-in rewarded ads only,
  never on money screens (see "Future: in-app ads" in [BUILD_PLAN.md](BUILD_PLAN.md)).
- **Loan or credit card referrals.** They can count as financial services under Google Play's rules (needing an
  organization account) and erode trust.
- **Selling or sharing data.** Never; the whole brand depends on it.

## Requirements

- **Developer account:** a personal Google Play account can sell in-app purchases. Declare "My app doesn't
  provide any financial features" in the Financial features declaration; if Google classes Savvo as a
  financial service, convert to an organization account (needs a verified website, such as savvo.web, and a
  D-U-N-S number; a sole proprietorship can be enough).
- **Testing before launch:** new personal accounts must run a closed test (at least 12 testers for 14 days at
  the time of writing; check Play Console).
- **Payments profile:** an individual merchant profile with your bank account and PAN, plus the RBI merchant
  verification through BillDesk that Google requires for Indian developers.
- **Tax:** ask a tax advisor about GST on sales to customers in India. Registering a sole proprietorship before
  Phase 2 gives GST invoices, simpler taxes and a D-U-N-S number if Google asks for an organization account.
- **Public details:** a personal account uses your legal name and address; for apps that earn money, Google
  may show them on the store listing.

## Open decisions

- [ ] Year Pass price: ₹699 or ₹599 (or a ₹379 Half-year Pass).
- [ ] Founder lifetime pass: price and cap (number of buyers or end date).
- [ ] What stays free in Export without a pass (suggestion: this month's PDF, once a month).
- [ ] Purchase checks on the phone or through a small server.
- [ ] Whether backup is free (suggested) or part of the Pass.
- [ ] When to register a sole proprietorship.
