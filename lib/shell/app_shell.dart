import 'dart:async';

import '../core/analytics.dart';
import 'package:flutter/cupertino.dart';

import '../features/activity/activity_screen.dart';
import '../features/home/home_screen.dart';
import '../features/insights/insights_screen.dart';
import '../features/settings/settings_screen.dart';
import '../core/format/currency.dart';
import '../features/activity/transaction_detail_screen.dart';
import '../features/permissions/permissions_sheet.dart';
import '../features/quick_add/quick_add_launches.dart';
import '../features/quick_add/quick_add_sheet.dart';
import '../features/recap/recap.dart';
import '../features/recap/recap_line.dart';
import '../features/recap/recaps_screen.dart';
import '../features/reminders/reminder_taps.dart';
import '../features/review/review_sheet.dart';
import '../data/models/category.dart';
import '../data/models/transaction.dart';
import '../features/notifications/notification_sync.dart';
import '../features/sms/sms_sync.dart';
import '../widgets/toast.dart';
import '../data/app_scope.dart';
import '../data/settings_store.dart';
import '../features/tour/progress.dart';
import '../features/tour/tour_keys.dart';
import '../features/tour/tour_overlay.dart';
import 'savvo_tab_bar.dart';
import 'shell_tabs.dart';

/// The 4-tab layout (Home, Activity, Insights, Settings) with a floating
/// [SavvoTabBar] over the content. The bar's centre + opens Quick add from
/// any tab.
///
/// Each tab has its own [CupertinoTabView] (own navigation stack), is built
/// the first time it is opened and then kept alive in an [IndexedStack], so switching tabs keeps scroll position and
/// pushed screens. Content scrolls *under* the bar so the glass has something
/// to blur; the bottom of [MediaQuery.padding] is raised by the bar's height
/// so screens can leave room at the end (see `SliverBottomInset`).
///
/// Android's back button pops the current tab's stack first, then exits.
/// Tapping the selected tab again pops it back to its first screen. The bar
/// slides away while a detail page (payment, Export…) is open.
class AppShell extends StatefulWidget {
  /// Creates the tab shell.
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _items = [
    SavvoTabItem(
      icon: CupertinoIcons.house,
      activeIcon: CupertinoIcons.house_fill,
      label: 'Home',
    ),
    SavvoTabItem(
      icon: CupertinoIcons.list_bullet,
      activeIcon: CupertinoIcons.list_bullet,
      label: 'Activity',
    ),
    SavvoTabItem(
      icon: CupertinoIcons.chart_bar,
      activeIcon: CupertinoIcons.chart_bar_fill,
      label: 'Insights',
    ),
    SavvoTabItem(
      icon: CupertinoIcons.gear,
      activeIcon: CupertinoIcons.gear_solid,
      label: 'Settings',
    ),
  ];

  final _navigatorKeys = List.generate(
    _items.length,
    (_) => GlobalKey<NavigatorState>(),
  );
  int _index = 0;

  /// Tabs that have been opened at least once. Others are not built until
  /// first visited, which keeps launch light and avoids laying out hidden
  /// tabs while Android briefly reports a zero-size window at startup.
  final _visited = <int>{0};

  /// Pages pushed on top of each tab's first screen. The tab bar hides while
  /// the current tab has any (detail screens, Export…): it belongs to the
  /// top level only.
  late final _depths = List<int>.filled(_items.length, 0);
  late final _observers = [
    for (var i = 0; i < _items.length; i++)
      _DepthObserver((depth) {
        if (_depths[i] == depth) return;
        // Navigator callbacks can fire mid-build; update after the frame.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _depths[i] = depth);
        });
      }),
  ];

  bool get _barVisible => _depths[_index] == 0;

  /// Drives the fade-through when switching tabs.
  late final AnimationController _switch;

  @override
  void initState() {
    super.initState();
    _switch = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      value: 1,
    );
    // Opened from the home screen widget: straight into Quick add.
    QuickAddLaunches.listen(_openFromWidget);
    // Opened from one of Savvo's notifications: straight to what it's about.
    ReminderTaps.listen(_openFromReminder);
    ShellTabs.requests.addListener(_onTabRequest);
    WidgetsBinding.instance
      ..addObserver(this)
      ..addPostFrameCallback((_) => _explainPermissions());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _explainPermissions();
  }

  bool _explaining = false;

  /// Explains what's still off (at most once a day), but never over the
  /// tour or anything the user has open.
  Future<void> _explainPermissions() async {
    if (!mounted || _explaining) return;
    if (_followingReminder) return;
    if (!SettingsScope.read(context).tourDone) return;
    if (ModalRoute.of(context)?.isCurrent != true) return;
    _explaining = true;
    try {
      await maybeShowPermissionsSheet(context);
    } finally {
      _explaining = false;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A bank SMS or payment app alert arrived while the app is open:
    // confirm it was logged.
    SmsScope.read(context).onNewPayments = (added) =>
        _confirmLogged(added, CupertinoIcons.chat_bubble_text_fill);
    NotificationScope.read(context).onNewPayments = (added) =>
        _confirmLogged(added, CupertinoIcons.bell_fill);
  }

  void _confirmLogged(List<Transaction> added, IconData icon) {
    if (!mounted) return;
    final t = added.last;
    showToast(
      context,
      '${formatRupees(t.amountPaise)} · ${t.payee} · ${t.category.label}',
      icon: icon,
      actionLabel: 'View',
      onAction: () {
        final nav = _navigatorKeys[_index].currentState;
        if (nav != null) openTransactionDetail(nav.context, t.id);
      },
    );
  }

  void _openFromWidget(Category? category) {
    // May come from initState (a tap made during onboarding): open after
    // the first frame.
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (mounted) showQuickAddSheet(context, category: category);
      })
      // An idle app draws no frame on its own.
      ..scheduleFrame();
  }

  /// True while a tapped notification is being opened, so nothing else
  /// opens over it.
  bool _followingReminder = false;

  void _openFromReminder(ReminderTap tap) {
    _followingReminder = true;
    // May come from initState (the tap that opened Savvo): after a frame.
    WidgetsBinding.instance
      ..addPostFrameCallback((_) async {
        await _followReminder(tap);
        _followingReminder = false;
      })
      ..scheduleFrame();
  }

  Future<void> _followReminder(ReminderTap tap) async {
    if (!mounted) return;
    final store = AppScope.read(context);
    switch (tap) {
      case OpenPaymentList():
        _select(ShellTabs.activity);
      case OpenPayment(:final id):
        // The background task may have saved it while Savvo was in memory.
        if (store.byId(id) == null) await store.load();
        if (!mounted) return;
        _select(ShellTabs.activity);
        await WidgetsBinding.instance.endOfFrame; // the tab may be new
        final nav = _navigatorKeys[ShellTabs.activity].currentState;
        // Deleted since: the list is the best place to land.
        if (nav == null || !nav.mounted || store.byId(id) == null) return;
        openTransactionDetail(nav.context, id);
      case OpenRecap(:final period, :final day):
        Recap? find() => Recap.of(
          store.transactions,
          period: period,
          anchor: day,
          now: store.now,
          cycle: SettingsScope.read(context).cycle,
        );
        if (find() == null) await store.load(); // saved while closed
        if (!mounted) return;
        _select(ShellTabs.insights);
        await WidgetsBinding.instance.endOfFrame; // the tab may be new
        final nav = _navigatorKeys[ShellTabs.insights].currentState;
        if (!mounted || nav == null || !nav.mounted) return;
        final recap = find();
        // Payments deleted since: the ones there are.
        unawaited(
          recap != null
              ? openRecap(nav.context, recap)
              : nav.push(
                  CupertinoPageRoute<void>(
                    builder: (_) => const RecapsScreen(),
                  ),
                ),
        );
      case AddSmallPayments():
        unawaited(
          store.needsReviewCount > 0
              ? showReviewSheet(context)
              : showQuickAddSheet(context),
        );
    }
  }

  @override
  void dispose() {
    QuickAddLaunches.stop(_openFromWidget);
    ReminderTaps.stop(_openFromReminder);
    WidgetsBinding.instance.removeObserver(this);
    ShellTabs.requests.removeListener(_onTabRequest);
    _switch.dispose();
    super.dispose();
  }

  void _onTabRequest() {
    final tab = ShellTabs.requests.value;
    if (tab != null && mounted) _select(tab);
  }

  void _select(int index) {
    if (index == 2) SettingsScope.read(context).setInsightsVisited();
    if (index != _index) {
      Analytics.tab(const ['home', 'activity', 'insights', 'settings'][index]);
    }
    if (index == _index) {
      _navigatorKeys[index].currentState?.popUntil((r) => r.isFirst);
    } else {
      setState(() {
        _index = index;
        _visited.add(index);
      });
      _switch.forward(from: 0);
    }
  }

  Widget _buildTab(int index) => switch (index) {
    0 => const HomeScreen(),
    1 => const ActivityScreen(),
    2 => const InsightsScreen(),
    _ => const SettingsScreen(),
  };

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // The tour runs on Home's first screen (also when replayed from
    // Settings, which switches back to Home first).
    final showTour = !SettingsScope.of(context).tourDone;
    if (showTour && (_index != 0 || _depths[0] != 0)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _navigatorKeys[0].currentState?.popUntil((r) => r.isFirst);
        if (_index != 0) _select(0);
      });
    }
    final contentInset =
        media.padding.bottom + (_barVisible ? SavvoTabBar.height : 0);

    return Stack(
      children: [
        NavigatorPopHandler(
          onPopWithResult: (_) =>
              _navigatorKeys[_index].currentState?.maybePop(),
          child: MediaQuery(
            data: media.copyWith(
              padding: media.padding.copyWith(bottom: contentInset),
            ),
            child: _FadeThrough(
              animation: _switch,
              child: IndexedStack(
                index: _index,
                children: [
                  for (var i = 0; i < _items.length; i++)
                    if (_visited.contains(i))
                      CupertinoTabView(
                        navigatorKey: _navigatorKeys[i],
                        navigatorObservers: [_observers[i]],
                        builder: (_) => _buildTab(i),
                      )
                    else
                      const SizedBox.shrink(),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: IgnorePointer(
            ignoring: !_barVisible,
            child: AnimatedSlide(
              offset: _barVisible ? Offset.zero : const Offset(0, 1),
              duration: const Duration(milliseconds: 280),
              curve: _barVisible ? Curves.easeOutCubic : Curves.easeInCubic,
              child: AnimatedOpacity(
                opacity: _barVisible ? 1 : 0,
                duration: const Duration(milliseconds: 220),
                child: SavvoTabBar(
                  rowKey: TourKeys.tabBar,
                  items: _items,
                  currentIndex: _index,
                  onTap: _select,
                  onCenterTap: () => showQuickAddSheet(context),
                  centerLabel: 'Quick add',
                ),
              ),
            ),
          ),
        ),
        if (showTour)
          Positioned.fill(
            child: TourOverlay(
              baseXp: Progress.of(context).xp,
              replay: SettingsScope.of(context).badges.contains('sharp_eye'),
              onDone: (completed) async {
                final settings = SettingsScope.read(context);
                if (completed) await settings.awardTour();
                await settings.setTourDone();
                await _explainPermissions();
              },
            ),
          ),
      ],
    );
  }
}

/// Fades the new tab in from 40% while it rises a few points into place.
class _FadeThrough extends StatelessWidget {
  const _FadeThrough({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
    );
    return FadeTransition(
      opacity: Tween<double>(begin: 0.4, end: 1).animate(curved),
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.012),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

/// Reports how many page routes sit above a navigator's first screen.
/// Popups and dialogs are ignored (they live on the root navigator anyway).
class _DepthObserver extends NavigatorObserver {
  _DepthObserver(this.onDepth);

  final ValueChanged<int> onDepth;
  int _pages = 0;

  void _change(Route<dynamic> route, int by) {
    if (route is! PageRoute) return;
    _pages = (_pages + by).clamp(0, 1 << 20);
    onDepth(_pages > 0 ? _pages - 1 : 0);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _change(route, 1);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _change(route, -1);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _change(route, -1);
}
