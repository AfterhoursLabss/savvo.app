import 'package:flutter/cupertino.dart';

import 'core/strings.dart';
import 'core/theme/theme.dart';
import 'data/app_scope.dart';
import 'data/category_store.dart';
import 'data/settings_store.dart';
import 'data/transaction_store.dart';
import 'features/app_update/app_update_source.dart';
import 'features/app_update/update_gate.dart';
import 'features/app_usage/usage_watch.dart';
import 'features/intro/intro_overlay.dart';
import 'features/notifications/notification_sync.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/reminders/reminders.dart';
import 'features/sms/sms_sync.dart';
import 'shell/app_shell.dart';
import 'widgets/theme_reveal.dart';

/// Root widget: provides the stores and the Savvo theme, then shows the
/// first-run welcome ([OnboardingScreen]) or the tab shell.
///
/// The theme follows [SettingsStore.themeMode] (system, light or dark);
/// changes made through [ThemeReveal] animate with a circular reveal. The
/// animated logo ([IntroOverlay]) plays once at launch.
class SavvoApp extends StatelessWidget {
  /// Creates the app around already-loaded stores.
  const SavvoApp({
    super.key,
    required this.store,
    required this.settings,
    required this.sms,
    required this.notifications,
    required this.usage,
    required this.reminders,
    required this.categories,
    this.updates,
    this.showIntro = true,
  });

  /// Transactions every screen reads from.
  final TransactionStore store;

  /// User preferences (theme, budget).
  final SettingsStore settings;

  /// Bank SMS sync (Android).
  final SmsSync sms;

  /// Payment app notification sync (Android).
  final NotificationSync notifications;

  /// When payment apps were open (Android).
  final UsageWatch usage;

  /// Savvo's own notifications (Android).
  final Reminders reminders;

  /// Custom categories and learned rules.
  final CategoryStore categories;

  /// Newer versions on Google Play, or null not to look for any.
  final AppUpdateSource? updates;

  /// Whether to play the animated logo at launch.
  final bool showIntro;

  @override
  Widget build(BuildContext context) {
    return SettingsScope(
      settings: settings,
      child: AppScope(
        store: store,
        child: CategoryScope(
          store: categories,
          child: SmsScope(
            sync: sms,
            child: NotificationScope(
              sync: notifications,
              child: UsageScope(
                watch: usage,
                child: ReminderScope(
                  reminders: reminders,
                  child: ListenableBuilder(
                    listenable: settings,
                    builder: (context, _) => CupertinoApp(
                      title: AppStrings.appName,
                      debugShowCheckedModeBanner: false,
                      theme: buildSavvoTheme(
                        brightness: settings.themeMode.brightness,
                        fontFamily: settings.font.family,
                      ),
                      // DefaultTextStyle makes text outside pages (intro, toasts) use
                      // the chosen font too.
                      builder: (context, child) => DefaultTextStyle(
                        style: CupertinoTheme.of(context).textTheme.textStyle,
                        child: ThemeReveal(
                          child: IntroOverlay(
                            enabled: showIntro,
                            child: UpdateGate(source: updates, child: child!),
                          ),
                        ),
                      ),
                      home: const _Root(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Welcome screens on first run, then the tab shell (cross-fade between).
class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final done = SettingsScope.of(context).onboardingDone;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      switchInCurve: Curves.easeOutCubic,
      child: done
          ? const AppShell(key: ValueKey('shell'))
          : const OnboardingScreen(key: ValueKey('onboarding')),
    );
  }
}
