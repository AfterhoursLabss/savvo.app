import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/format/currency.dart';
import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../data/settings_store.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/savvo_button.dart';
import '../../widgets/savvo_mark.dart';
import '../../widgets/savvo_wordmark.dart';
import '../../widgets/pressable.dart';
import '../app_usage/usage_watch.dart';
import '../notifications/notification_sync.dart';
import '../sms/sms_sync.dart';

/// First-run welcome, short steps with one big button each:
/// 1. what Savvo does; 2. privacy, and turning on bank SMS (Android);
/// 3. (Android) payment app alerts, for small payments banks don't text
/// about; 4. (Android) usage access, to ask about money sent with apps
/// that send no alert for it; 5. monthly income (optional); 6. monthly
/// budget (suggested from income).
///
/// Finishing or skipping saves what was entered and sets
/// [SettingsStore.onboardingDone]; the app then shows the tab shell and the
/// product tour.
class OnboardingScreen extends StatefulWidget {
  /// Creates the welcome flow.
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

enum _StepId { welcome, privacy, alerts, usage, income, budget }

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final _flow = [
    _StepId.welcome,
    _StepId.privacy,
    if (NotificationScope.read(context).isSupported) _StepId.alerts,
    if (UsageScope.read(context).isSupported) _StepId.usage,
    _StepId.income,
    _StepId.budget,
  ];
  int get _steps => _flow.length;
  final _pages = PageController();
  final _income = TextEditingController();
  late final _budget = TextEditingController(
    text: (SettingsScope.read(context).monthlyBudgetPaise ~/ 100).toString(),
  );
  int _page = 0;
  bool _budgetTouched = false;
  bool _enablingSms = false;

  @override
  void initState() {
    super.initState();
    final income = SettingsScope.read(context).monthlyIncomePaise;
    if (income > 0) _income.text = (income ~/ 100).toString();
  }

  @override
  void dispose() {
    _pages.dispose();
    _income.dispose();
    _budget.dispose();
    super.dispose();
  }

  int get _incomeRupees => int.tryParse(_income.text) ?? 0;
  int get _budgetRupees => int.tryParse(_budget.text) ?? 0;

  void _next() {
    HapticFeedback.lightImpact();
    FocusScope.of(context).unfocus();
    if (_flow[_page] == _StepId.income &&
        !_budgetTouched &&
        _incomeRupees > 0) {
      // Suggest spending 70% of income, rounded to ₹1,000.
      _budget.text = ((_incomeRupees * 0.7 / 1000).round() * 1000).toString();
    }
    if (_page == _steps - 1) {
      _finish();
      return;
    }
    _pages.nextPage(
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _enableSms() async {
    setState(() => _enablingSms = true);
    await SmsScope.read(context).enable();
    if (!mounted) return;
    setState(() => _enablingSms = false);
    _next();
  }

  Future<void> _allowAlerts() async {
    // Access is picked up when the user comes back (NotificationSync).
    await NotificationScope.read(context).openAccessSettings();
    if (mounted) _next();
  }

  Future<void> _allowUsage() async {
    // Access is picked up when the user comes back (UsageWatch).
    await UsageScope.read(context).openAccessSettings();
    if (mounted) _next();
  }

  Future<void> _finish() async {
    final settings = SettingsScope.read(context);
    HapticFeedback.mediumImpact();
    if (_incomeRupees > 0) await settings.setMonthlyIncome(_incomeRupees * 100);
    if (_budgetRupees > 0) await settings.setMonthlyBudget(_budgetRupees * 100);
    await settings.setOnboardingDone();
  }

  @override
  Widget build(BuildContext context) {
    final sms = SmsScope.of(context);
    return CupertinoPageScaffold(
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SavvoSpacing.lg,
                SavvoSpacing.xs,
                SavvoSpacing.xs,
                0,
              ),
              child: Row(
                children: [
                  _Dots(count: _steps, index: _page),
                  const Spacer(),
                  CupertinoButton(
                    onPressed: _finish,
                    child: const Text('Skip'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                // Buttons move the flow so fields are never half-swiped.
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (i) => setState(() => _page = i),
                children: [for (final id in _flow) _stepFor(id)],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SavvoSpacing.lg,
                0,
                SavvoSpacing.lg,
                SavvoSpacing.md,
              ),
              child: switch (_flow[_page]) {
                _StepId.welcome => SavvoButton(
                  label: 'Get started',
                  onPressed: _next,
                ),
                _StepId.privacy when sms.isSupported => Column(
                  children: [
                    SavvoButton(
                      label: 'Turn on bank SMS',
                      loading: _enablingSms,
                      onPressed: _enableSms,
                    ),
                    CupertinoButton(
                      onPressed: _next,
                      child: const Text('Not now'),
                    ),
                  ],
                ),
                _StepId.privacy => SavvoButton(
                  label: 'Continue',
                  onPressed: _next,
                ),
                _StepId.alerts => Column(
                  children: [
                    SavvoButton(
                      label: 'Allow payment alerts',
                      onPressed: _allowAlerts,
                    ),
                    CupertinoButton(
                      onPressed: _next,
                      child: const Text('Not now'),
                    ),
                  ],
                ),
                _StepId.usage => Column(
                  children: [
                    SavvoButton(
                      label: 'Allow usage access',
                      onPressed: _allowUsage,
                    ),
                    CupertinoButton(
                      onPressed: _next,
                      child: const Text('Not now'),
                    ),
                  ],
                ),
                _StepId.income => SavvoButton(
                  label: _incomeRupees > 0 ? 'Continue' : 'Skip for now',
                  style: _incomeRupees > 0
                      ? SavvoButtonStyle.primary
                      : SavvoButtonStyle.tinted,
                  onPressed: _next,
                ),
                _StepId.budget => SavvoButton(
                  label: _budgetRupees > 0
                      ? 'Start using Savvo'
                      : 'Add a budget to start',
                  onPressed: _budgetRupees > 0 ? _next : null,
                ),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepFor(_StepId id) => switch (id) {
    _StepId.welcome => const _Step(
      hero: _WelcomeHero(),
      body:
          'Savvo logs your UPI payments from bank SMS, sorts '
          'them and tells you what it noticed. You just glance.',
      points: [
        (CupertinoIcons.envelope_fill, 'Reads bank SMS, logs payments'),
        (CupertinoIcons.square_grid_2x2_fill, 'Sorts them into categories'),
        (CupertinoIcons.sparkles, 'Spots habits and saves you money'),
      ],
    ),
    _StepId.privacy => const _Step(
      hero: _IconHero(CupertinoIcons.lock_shield_fill),
      title: 'Your money stays on your phone',
      body: 'No account, no sign-up, no servers.',
      points: [
        (
          CupertinoIcons.checkmark_shield_fill,
          'Only bank messages are read, never personal chats',
        ),
        (
          CupertinoIcons.device_phone_portrait,
          'Payments are stored on this phone only',
        ),
        (
          CupertinoIcons.slider_horizontal_3,
          'Turn SMS off any time in Settings',
        ),
      ],
    ),
    _StepId.alerts => const _Step(
      hero: _IconHero(CupertinoIcons.bell_fill),
      title: 'Catch the small ones too',
      body:
          'Banks skip SMS for small UPI payments, like a ₹20 chai. Savvo can '
          'log them from your payment app alerts instead.',
      points: [
        (
          CupertinoIcons.checkmark_shield_fill,
          'Only UPI and bank apps (Google Pay, PhonePe, Paytm…), never chats',
        ),
        (
          CupertinoIcons.device_phone_portrait,
          'Read on this phone, never uploaded',
        ),
        (
          CupertinoIcons.slider_horizontal_3,
          'Turn Savvo on in the next screen, off any time',
        ),
      ],
    ),
    _StepId.usage => const _Step(
      hero: _IconHero(CupertinoIcons.arrow_up_right),
      title: 'And money you send',
      body:
          "Google Pay and PhonePe don't alert you about money you send. "
          'Savvo can notice you used one and ask if you paid.',
      points: [
        (
          CupertinoIcons.checkmark_shield_fill,
          'Only sees when a payment app was open, never the screen',
        ),
        (
          CupertinoIcons.device_phone_portrait,
          'Checked on this phone, never uploaded',
        ),
        (
          CupertinoIcons.slider_horizontal_3,
          'Turn Savvo on in the next screen, off any time',
        ),
      ],
    ),
    _StepId.income => _Step(
      hero: const _IconHero(CupertinoIcons.arrow_down_left),
      title: 'What comes in each month?',
      body:
          "Your salary or usual income. Home shows what's left "
          'after spending. You can skip this.',
      field: _AmountField(
        controller: _income,
        onChanged: (_) => setState(() {}),
      ),
    ),
    _StepId.budget => _Step(
      hero: const _IconHero(CupertinoIcons.chart_pie_fill),
      title: 'How much do you want to spend?',
      body: _incomeRupees > 0
          ? 'Spending 70–80% of ${formatRupees(_incomeRupees * 100)} '
                'leaves the rest for savings.'
          : 'A monthly budget. Savvo tells you when you are '
                'getting close.',
      field: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _AmountField(
            controller: _budget,
            onChanged: (_) => setState(() => _budgetTouched = true),
          ),
          if (_incomeRupees > 0) ...[
            const SizedBox(height: SavvoSpacing.sm),
            Wrap(
              spacing: SavvoSpacing.xs,
              children: [
                for (final p in const [50, 70, 80])
                  _Chip(
                    label: '$p% of income',
                    selected:
                        _budgetRupees ==
                        (_incomeRupees * p / 100 / 1000).round() * 1000,
                    onTap: () => setState(() {
                      _budgetTouched = true;
                      _budget.text =
                          ((_incomeRupees * p / 100 / 1000).round() * 1000)
                              .toString();
                    }),
                  ),
              ],
            ),
          ],
        ],
      ),
    ),
  };
}

/// One step: a hero, title, body, then either feature points or a field.
class _Step extends StatelessWidget {
  const _Step({
    required this.hero,
    this.title,
    required this.body,
    this.points = const [],
    this.field,
  });

  final Widget hero;

  /// Large heading under the hero. Welcome has none: its hero already says
  /// the name and tagline.
  final String? title;
  final String body;
  final List<(IconData, String)> points;
  final Widget? field;

  @override
  Widget build(BuildContext context) {
    final accent = CupertinoDynamicColor.resolve(SavvoColors.deepMint, context);
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: SavvoSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: SavvoSpacing.xxl),
          FadeSlideIn(child: Center(child: hero)),
          const SizedBox(height: SavvoSpacing.xl),
          if (title case final title?) ...[
            FadeSlideIn(
              index: 1,
              child: Text(title, style: SavvoText.largeTitle.resolve(context)),
            ),
            const SizedBox(height: SavvoSpacing.xs),
          ],
          FadeSlideIn(
            index: 2,
            child: Text(body, style: SavvoText.secondary.resolve(context)),
          ),
          const SizedBox(height: SavvoSpacing.xl),
          for (final (i, (icon, text)) in points.indexed)
            FadeSlideIn(
              index: 3 + i,
              child: Padding(
                padding: const EdgeInsets.only(bottom: SavvoSpacing.md),
                child: Row(
                  children: [
                    Icon(icon, size: 22, color: accent),
                    const SizedBox(width: SavvoSpacing.sm),
                    Expanded(
                      child: Text(text, style: SavvoText.body.resolve(context)),
                    ),
                  ],
                ),
              ),
            ),
          if (field != null) FadeSlideIn(index: 3, child: field!),
        ],
      ),
    );
  }
}

/// Welcome's hero: the logo, the name set large, and the tagline right
/// under it.
class _WelcomeHero extends StatelessWidget {
  const _WelcomeHero();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const SavvoLogo(size: 112),
      const SizedBox(height: SavvoSpacing.md),
      const SavvoWordmark(size: 36),
      const SizedBox(height: SavvoSpacing.sm),
      Text(
        AppStrings.appTagline,
        textAlign: TextAlign.center,
        style: SavvoText.title
            .copyWith(color: SavvoColors.inkSecondary)
            .resolve(context),
      ),
    ],
  );
}

class _IconHero extends StatelessWidget {
  const _IconHero(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 112,
    height: 112,
    decoration: const BoxDecoration(
      color: SavvoColors.mint,
      shape: BoxShape.circle,
    ),
    child: Icon(icon, size: 52, color: SavvoColors.onTile),
  );
}

class _AmountField extends StatelessWidget {
  const _AmountField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => CupertinoTextField(
    controller: controller,
    onChanged: onChanged,
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    placeholder: '0',
    style: SavvoText.title.resolve(context),
    padding: const EdgeInsets.all(SavvoSpacing.md),
    prefix: Padding(
      padding: const EdgeInsets.only(left: SavvoSpacing.md),
      child: Text('₹', style: SavvoText.title.resolve(context)),
    ),
  );
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(
        horizontal: SavvoSpacing.md,
        vertical: SavvoSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: selected
            ? SavvoColors.mint
            : CupertinoDynamicColor.resolve(SavvoColors.track, context),
        borderRadius: BorderRadius.circular(SavvoRadius.pill),
      ),
      child: Text(
        label,
        style: SavvoText.caption
            .copyWith(
              fontWeight: FontWeight.w600,
              color: selected ? SavvoColors.onTile : SavvoColors.ink,
            )
            .resolve(context),
      ),
    ),
  );
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < count; i++)
        AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.only(right: 6),
          width: i == index ? 20 : 6,
          height: 6,
          decoration: BoxDecoration(
            color: CupertinoDynamicColor.resolve(
              i <= index ? SavvoColors.deepMint : SavvoColors.track,
              context,
            ),
            borderRadius: BorderRadius.circular(SavvoRadius.pill),
          ),
        ),
    ],
  );
}
