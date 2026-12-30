import '../../core/analytics.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../data/app_scope.dart';
import '../../data/settings_store.dart';
import '../../widgets/fade_slide_in.dart';
import '../../widgets/savvo_button.dart';
import '../../widgets/savvo_mark.dart';
import '../../widgets/savvo_wordmark.dart';
import '../app_usage/usage_watch.dart';
import '../notifications/notification_sync.dart';
import '../reminders/reminders.dart';
import '../sms/sms_sync.dart';

/// First-run welcome, short steps with one big button each:
/// 1. what Savvo does; 2. privacy, and turning on bank SMS (Android);
/// 3. (Android) payment app alerts, for small payments banks don't text
/// about; 4. (Android) usage access, to ask about money sent with apps
/// that send no alert for it; 5. (Android) Savvo's own quiet notifications;
/// 6. monthly income (optional). A monthly
/// budget is an XP unlock (60 XP, reached during the tour), so it isn't
/// asked here.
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

enum _StepId { welcome, privacy, alerts, usage, reminders, income }

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final _flow = [
    _StepId.welcome,
    _StepId.privacy,
    if (NotificationScope.read(context).isSupported) _StepId.alerts,
    if (UsageScope.read(context).isSupported) _StepId.usage,
    if (ReminderScope.read(context).isSupported) _StepId.reminders,
    _StepId.income,
  ];
  int get _steps => _flow.length;
  final _pages = PageController();
  final _income = TextEditingController();
  int _page = 0;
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
    super.dispose();
  }

  int get _incomeRupees => int.tryParse(_income.text) ?? 0;

  void _next() {
    HapticFeedback.lightImpact();
    FocusScope.of(context).unfocus();
    if (_page == _steps - 1) {
      // Every access was just explained: don't ask again right away.
      // (Skip leaves this out, so the permissions sheet explains them.)
      SettingsScope.read(
        context,
      ).setLastPermissionPrompt(AppScope.read(context).now);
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

  Future<void> _allowReminders() async {
    await ReminderScope.read(context).askPermission();
    if (mounted) _next();
  }

  Future<void> _finish() async {
    final settings = SettingsScope.read(context);
    HapticFeedback.mediumImpact();
    if (_incomeRupees > 0) await settings.setMonthlyIncome(_incomeRupees * 100);
    await settings.setOnboardingDone();
    Analytics.log(AnalyticsEvent.onboardingDone);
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
                _StepId.reminders => Column(
                  children: [
                    SavvoButton(
                      label: 'Allow notifications',
                      onPressed: _allowReminders,
                    ),
                    CupertinoButton(
                      onPressed: _next,
                      child: const Text('Not now'),
                    ),
                  ],
                ),
                _StepId.income => SavvoButton(
                  label: _incomeRupees > 0
                      ? 'Start using Savvo'
                      : 'Skip for now',
                  style: _incomeRupees > 0
                      ? SavvoButtonStyle.primary
                      : SavvoButtonStyle.tinted,
                  onPressed: _next,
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
    _StepId.reminders => const _Step(
      hero: _IconHero(CupertinoIcons.moon_fill),
      title: 'A quiet note, now and then',
      body:
          'Savvo can show what you just spent, ask once in the evening about '
          'small payments, and say when a new recap is ready.',
      points: [
        (
          CupertinoIcons.checkmark_circle_fill,
          'A couple of minutes after you pay, never the same second',
        ),
        (
          CupertinoIcons.moon_fill,
          "9 pm, only if you haven't added anything that day",
        ),
        (
          CupertinoIcons.slider_horizontal_3,
          'Change the time or turn any of them off in Settings',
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
    decoration: savvoFieldDecoration,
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
