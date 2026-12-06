import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/theme/theme.dart';
import '../../widgets/savvo_button.dart';
import '../../widgets/savvo_mark.dart';
import 'tour_keys.dart';

/// One stop on the tour: what to light up and what to say.
class TourStep {
  /// Creates a step pointing at [key] (or a tab bar [slot] when set).
  const TourStep({
    required this.key,
    required this.title,
    required this.body,
    this.slot,
    this.xp = 20,
  });

  /// Widget to spotlight.
  final GlobalKey key;

  /// For the tab bar: which of its 5 slots (0 Home … 2 the + … 4 Settings).
  final int? slot;

  /// Short headline.
  final String title;

  /// One or two sentences.
  final String body;

  /// Points earned for this step.
  final int xp;
}

/// The default tour over Home and the tab bar.
final List<TourStep> defaultTourSteps = [
  TourStep(
    key: TourKeys.summary,
    title: 'Your month at a glance',
    body: 'What you spent, money in and out, and how much budget is left.',
  ),
  TourStep(
    key: TourKeys.income,
    title: "What's left of your income",
    body: 'Income minus spending, live. Tap it any time to change your income.',
  ),
  TourStep(
    key: TourKeys.nudges,
    title: 'Savvo noticed',
    body:
        'Swipe for heads-ups, tips and fun facts about where your money goes.',
  ),
  TourStep(
    key: TourKeys.tabBar,
    slot: 2,
    title: 'Add in a second',
    body: 'Paid in cash? Tap + and type "200 petrol". Savvo sorts it.',
  ),
  TourStep(
    key: TourKeys.tabBar,
    slot: 1,
    title: 'Every payment',
    body: 'Search, filter money in and out, swipe to change a category.',
  ),
  TourStep(
    key: TourKeys.tabBar,
    slot: 3,
    title: 'Where it all goes',
    body: 'Spending by category for any week, month or year.',
  ),
];

/// Gamified product tour drawn over the app: a dimmed screen with a
/// spotlight on one part at a time, a speech card with "+20 XP", an XP bar,
/// and a badge with confetti at the end. Tap anywhere or Next to advance.
///
/// Steps whose widget isn't on screen (e.g. no "Savvo noticed" yet) are
/// skipped. Calls [onDone] once when the tour ends, with `completed` false
/// when it was skipped (no XP for skipping).
class TourOverlay extends StatefulWidget {
  /// Creates the tour.
  TourOverlay({
    super.key,
    required this.onDone,
    List<TourStep>? steps,
    this.baseXp = 0,
    this.replay = false,
  }) : steps = steps ?? defaultTourSteps;

  /// XP the user already has; the bar counts on from here.
  final int baseXp;

  /// True when the tour was finished before: its XP and badge are already
  /// saved, so this run shows them as earned instead of adding them again.
  final bool replay;

  /// The stops, in order.
  final List<TourStep> steps;

  /// Called once when the tour ends.
  final ValueChanged<bool> onDone;

  /// Badge earned at the end.
  static const badge = 'Sharp Eye';

  @override
  State<TourOverlay> createState() => _TourOverlayState();
}

class _TourOverlayState extends State<TourOverlay>
    with TickerProviderStateMixin {
  late List<TourStep> _steps = widget.steps;
  int _index = 0;
  int _xp = 0;
  Rect? _hole;
  bool _celebrating = false;
  late final AnimationController _confetti;

  /// XP this run of the tour is worth (nothing on a replay).
  int get _tourXp =>
      widget.replay ? 0 : _steps.fold(0, (s, x) => s + x.xp) + 20;

  @override
  void initState() {
    super.initState();
    _confetti = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    // Let Home's cards finish sliding in before measuring them.
    Future<void>.delayed(const Duration(milliseconds: 900), _start);
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  void _start() {
    if (!mounted) return;
    // Keep only steps whose widget is on screen.
    _steps = [
      for (final s in widget.steps)
        if (s.key.currentContext != null) s,
    ];
    if (_steps.isEmpty) {
      _celebrate();
      return;
    }
    _show(0);
  }

  Future<void> _show(int i) async {
    final ctx = _steps[i].key.currentContext;
    if (ctx != null && _steps[i].slot == null) {
      await Scrollable.ensureVisible(
        ctx,
        alignment: 0.25,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
    // Measure after the scroll has settled for a frame.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    setState(() {
      _index = i;
      _hole = _rectFor(_steps[i]);
    });
  }

  Rect? _rectFor(TourStep step) {
    final box = step.key.currentContext?.findRenderObject() as RenderBox?;
    final me = context.findRenderObject() as RenderBox?;
    if (box == null || me == null || !box.hasSize) return null;
    final topLeft = me.globalToLocal(box.localToGlobal(Offset.zero));
    var rect = topLeft & box.size;
    if (step.slot != null) {
      final inner = rect.deflate(SavvoSpacing.xxs + 2);
      final w = inner.width / 5;
      rect = Rect.fromLTWH(
        inner.left + w * step.slot!,
        inner.top,
        w,
        inner.height,
      );
    }
    return rect.inflate(6);
  }

  void _next() {
    if (_celebrating) return;
    HapticFeedback.lightImpact();
    if (!widget.replay) setState(() => _xp += _steps[_index].xp);
    if (_index + 1 < _steps.length) {
      _show(_index + 1);
    } else {
      _celebrate();
    }
  }

  void _celebrate() {
    HapticFeedback.mediumImpact();
    setState(() {
      _celebrating = true;
      _hole = null;
      _xp = _tourXp;
    });
    _confetti.forward(from: 0);
  }

  void _skip() {
    HapticFeedback.selectionClick();
    widget.onDone(false);
  }

  void _finish() {
    HapticFeedback.selectionClick();
    widget.onDone(true);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final hole = _hole;
    final step = _steps.isEmpty ? null : _steps[_index];
    final below = hole == null || hole.center.dy < size.height * 0.55;

    return Stack(
      children: [
        // Dim layer with a spotlight hole that glides between steps.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _next,
            child: TweenAnimationBuilder<Rect?>(
              tween: RectTween(
                end:
                    hole ??
                    Rect.fromCenter(
                      center: size.center(Offset.zero),
                      width: 0,
                      height: 0,
                    ),
              ),
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutCubic,
              builder: (context, r, _) => CustomPaint(
                painter: _SpotlightPainter(
                  hole: r,
                  dim: const Color(0xB3000000),
                  ring: SavvoColors.mint,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: MediaQuery.paddingOf(context).top + SavvoSpacing.xs,
          left: SavvoSpacing.lg,
          right: SavvoSpacing.lg,
          child: _XpBar(
            xp: widget.baseXp + _xp,
            total: widget.baseXp + _tourXp,
          ),
        ),
        if (!_celebrating && step != null && hole != null)
          AnimatedPositioned(
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeOutCubic,
            left: SavvoSpacing.lg,
            right: SavvoSpacing.lg,
            top: below ? hole.bottom + SavvoSpacing.sm : null,
            bottom: below ? null : size.height - hole.top + SavvoSpacing.sm,
            child: _Bubble(
              key: ValueKey(_index),
              step: step,
              replay: widget.replay,
              index: _index,
              count: _steps.length,
              onNext: _next,
              onSkip: _skip,
            ),
          ),
        if (_celebrating) ...[
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _confetti,
                builder: (context, _) =>
                    CustomPaint(painter: _ConfettiPainter(_confetti.value)),
              ),
            ),
          ),
          Center(
            child: _BadgeCard(
              xp: _tourXp,
              total: widget.baseXp + _tourXp,
              replay: widget.replay,
              onDone: _finish,
            ),
          ),
        ],
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    super.key,
    required this.step,
    required this.index,
    required this.count,
    required this.onNext,
    required this.onSkip,
    this.replay = false,
  });

  final TourStep step;
  final bool replay;
  final int index;
  final int count;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final accent = CupertinoDynamicColor.resolve(SavvoColors.deepMint, context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.9, end: 1),
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutBack,
      builder: (context, s, child) => Transform.scale(scale: s, child: child),
      child: Container(
        padding: const EdgeInsets.all(SavvoSpacing.md),
        decoration: BoxDecoration(
          color: CupertinoDynamicColor.resolve(SavvoColors.background, context),
          borderRadius: BorderRadius.circular(SavvoRadius.card),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Step ${index + 1} of $count',
                  style: SavvoText.caption.resolve(context),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SavvoSpacing.xs,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: SavvoColors.butter,
                    borderRadius: BorderRadius.circular(SavvoRadius.pill),
                  ),
                  child: Text(
                    replay ? '✓ Earned' : '+${step.xp} XP',
                    style: SavvoText.caption.copyWith(
                      fontWeight: FontWeight.w700,
                      color: SavvoColors.onTile,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: SavvoSpacing.xxs),
            Text(step.title, style: SavvoText.title.resolve(context)),
            const SizedBox(height: SavvoSpacing.xxs),
            Text(step.body, style: SavvoText.secondary.resolve(context)),
            const SizedBox(height: SavvoSpacing.sm),
            Row(
              children: [
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: onSkip,
                  child: Text(
                    'Skip tour',
                    style: SavvoText.secondary.resolve(context),
                  ),
                ),
                const Spacer(),
                SavvoButton(
                  label: index + 1 == count ? 'Finish' : 'Next',
                  compact: true,
                  expand: false,
                  onPressed: onNext,
                ),
              ],
            ),
            Text(
              'Tap anywhere to continue',
              style: SavvoText.caption
                  .copyWith(fontSize: 11, color: accent)
                  .resolve(context),
            ),
          ],
        ),
      ),
    );
  }
}

/// "⚡ 60 / 140 XP" with a filling bar.
class _XpBar extends StatelessWidget {
  const _XpBar({required this.xp, required this.total});

  final int xp;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          CupertinoIcons.bolt_fill,
          size: 16,
          color: SavvoColors.butter,
        ),
        const SizedBox(width: SavvoSpacing.xxs),
        TweenAnimationBuilder<double>(
          tween: Tween(end: xp.toDouble()),
          duration: const Duration(milliseconds: 500),
          builder: (context, v, _) => Text(
            '${v.round()} XP',
            style: SavvoText.caption.copyWith(
              color: const Color(0xFFFFFFFF),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: SavvoSpacing.xs),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(SavvoRadius.pill),
            child: SizedBox(
              height: 6,
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: ColoredBox(color: Color(0x40FFFFFF)),
                  ),
                  TweenAnimationBuilder<double>(
                    tween: Tween(end: total == 0 ? 0 : xp / total),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: v.clamp(0, 1),
                      heightFactor: 1,
                      child: const ColoredBox(color: SavvoColors.mint),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({
    required this.xp,
    required this.total,
    required this.replay,
    required this.onDone,
  });

  final int xp;
  final int total;
  final bool replay;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.6, end: 1),
      duration: const Duration(milliseconds: 600),
      curve: Curves.elasticOut,
      builder: (context, s, child) => Transform.scale(scale: s, child: child),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: SavvoSpacing.xl),
        padding: const EdgeInsets.all(SavvoSpacing.lg),
        decoration: BoxDecoration(
          color: CupertinoDynamicColor.resolve(SavvoColors.background, context),
          borderRadius: BorderRadius.circular(SavvoRadius.sheet),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(
                color: SavvoColors.mint,
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: SavvoLogo(size: 60, interactive: false, onMint: true),
              ),
            ),
            const SizedBox(height: SavvoSpacing.md),
            Text(
              replay ? 'Already yours' : 'Badge unlocked',
              style: SavvoText.caption.resolve(context),
            ),
            Text(
              TourOverlay.badge,
              style: SavvoText.largeTitle.resolve(context),
            ),
            const SizedBox(height: SavvoSpacing.xxs),
            Text(
              replay ? '$total XP in total' : '+$xp XP · $total XP in total',
              style: SavvoText.bodyStrong
                  .copyWith(color: SavvoColors.deepMint)
                  .resolve(context),
            ),
            const SizedBox(height: SavvoSpacing.xs),
            Text(
              'Your XP is saved. Tap the ⚡ chip on Home to see your level '
              'and badges.',
              textAlign: TextAlign.center,
              style: SavvoText.secondary.resolve(context),
            ),
            const SizedBox(height: SavvoSpacing.lg),
            SavvoButton(label: "Let's go", onPressed: onDone),
          ],
        ),
      ),
    );
  }
}

/// Dims everything except a rounded [hole], which gets a mint ring.
class _SpotlightPainter extends CustomPainter {
  _SpotlightPainter({
    required this.hole,
    required this.dim,
    required this.ring,
  });

  final Rect? hole;
  final Color dim;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    final screen = Path()..addRect(Offset.zero & size);
    final r = hole;
    if (r == null || r.isEmpty) {
      canvas.drawPath(screen, Paint()..color = dim);
      return;
    }
    final rrect = RRect.fromRectAndRadius(
      r,
      Radius.circular(math.min(SavvoRadius.card + 4, r.shortestSide / 2)),
    );
    canvas.drawPath(
      Path.combine(PathOperation.difference, screen, Path()..addRRect(rrect)),
      Paint()..color = dim,
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = ring
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_SpotlightPainter old) =>
      old.hole != hole || old.dim != dim;
}

/// One burst of confetti falling from the top; [t] runs 0 → 1 once.
class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t);

  final double t;

  static const _colors = [
    SavvoColors.mint,
    SavvoColors.peach,
    SavvoColors.lavender,
    SavvoColors.butter,
    SavvoColors.sky,
    SavvoColors.rose,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (t == 0 || t == 1) return;
    final rnd = math.Random(7);
    final paint = Paint();
    for (var i = 0; i < 60; i++) {
      final x0 = rnd.nextDouble() * size.width;
      final drift = (rnd.nextDouble() - 0.5) * 120;
      final speed = 0.6 + rnd.nextDouble() * 0.6;
      final y = -20 + t * speed * (size.height + 40);
      final x = x0 + drift * t;
      final spin = t * 10 * (rnd.nextBool() ? 1 : -1);
      paint.color = _colors[i % _colors.length].withValues(
        alpha: (1 - t).clamp(0, 1),
      );
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(spin)
        ..drawRect(const Rect.fromLTWH(-4, -2, 8, 4), paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
