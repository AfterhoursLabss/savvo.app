import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/theme/theme.dart';
import '../../widgets/confetti.dart';
import '../../widgets/savvo_button.dart';
import 'unlocks.dart';

/// Plays the unlock celebration for [info] over everything, Duolingo-style:
/// the lock pops in, shakes and bursts open, the feature's badge springs out
/// with light rays and confetti, then "Unlocked!" and what it does. Returns
/// true when the user taps "Try it".
Future<bool> showUnlockCelebration(
  BuildContext context,
  UnlockInfo info,
) async {
  final tryIt = await Navigator.of(context, rootNavigator: true).push<bool>(
    PageRouteBuilder<bool>(
      opaque: false,
      transitionDuration: Duration.zero,
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, _, _) => UnlockCelebration(info: info),
      transitionsBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
  return tryIt ?? false;
}

/// The full-screen celebration (see [showUnlockCelebration]).
class UnlockCelebration extends StatefulWidget {
  /// Creates the celebration for [info].
  const UnlockCelebration({super.key, required this.info});

  /// The feature just unlocked.
  final UnlockInfo info;

  @override
  State<UnlockCelebration> createState() => _UnlockCelebrationState();
}

class _UnlockCelebrationState extends State<UnlockCelebration>
    with TickerProviderStateMixin {
  /// The whole sequence, 0 → 1 once.
  late final AnimationController _t = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  late final AnimationController _confetti = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );
  var _burst = false;
  var _revealed = false;

  // Moments in the sequence (fractions of [_t]).
  static const _breakAt = 0.32;
  static const _revealAt = 0.40;

  @override
  void initState() {
    super.initState();
    _t.addListener(_onTick);
    HapticFeedback.selectionClick();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.of(context).disableAnimations) {
        _t.value = 1;
        _revealed = _burst = true;
      } else {
        _t.forward();
      }
    });
  }

  void _onTick() {
    if (!_burst && _t.value >= _breakAt) {
      _burst = true;
      HapticFeedback.heavyImpact();
    }
    if (!_revealed && _t.value >= _revealAt) {
      _revealed = true;
      HapticFeedback.mediumImpact();
      _confetti.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _t.dispose();
    _confetti.dispose();
    super.dispose();
  }

  /// 0 → 1 between [a] and [b] of the sequence, shaped by [curve].
  double _seg(double a, double b, [Curve curve = Curves.easeOutCubic]) =>
      curve.transform(((_t.value - a) / (b - a)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final info = widget.info;
    return Semantics(
      label: '${info.title} unlocked',
      liveRegion: true,
      child: AnimatedBuilder(
        animation: Listenable.merge([_t, _confetti]),
        builder: (context, _) {
          final backdrop = _seg(0, 0.12);
          // The lock: pops in, shakes, then bursts.
          final lockIn = _seg(0.02, 0.16, Curves.easeOutBack);
          final shake = _t.value > 0.16 && _t.value < _breakAt
              ? math.sin(_seg(0.16, _breakAt, Curves.linear) * math.pi * 8) *
                    0.18 *
                    (1 - _seg(0.16, _breakAt, Curves.linear))
              : 0.0;
          final lockOut = _seg(_breakAt, _breakAt + 0.06, Curves.easeIn);
          // The ring that flashes out when it bursts.
          final ring = _seg(_breakAt, _breakAt + 0.2);
          // The badge springs out with slow light rays behind it.
          final badge = _seg(_revealAt, _revealAt + 0.22, Curves.elasticOut);
          final rays = _seg(_revealAt, _revealAt + 0.15);
          final title = _seg(0.52, 0.64, Curves.easeOutBack);
          final name = _seg(0.58, 0.72);
          final blurb = _seg(0.62, 0.76);
          final actions = _seg(0.78, 0.94);

          return ColoredBox(
            color: SavvoColors.celebration.withValues(
              alpha: SavvoColors.celebration.a * backdrop,
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: ConfettiPainter(_confetti.value),
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: SavvoSpacing.lg,
                    ),
                    child: Column(
                      children: [
                        const Spacer(flex: 3),
                        SizedBox.square(
                          dimension: 260,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Opacity(
                                opacity: rays,
                                child: Transform.rotate(
                                  angle: _t.value * math.pi / 3,
                                  child: CustomPaint(
                                    size: const Size.square(260),
                                    painter: _RaysPainter(info.tint),
                                  ),
                                ),
                              ),
                              if (ring > 0 && ring < 1)
                                Container(
                                  width: 120 + 140 * ring,
                                  height: 120 + 140 * ring,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: info.tint.withValues(
                                        alpha: 1 - ring,
                                      ),
                                      width: 6 * (1 - ring) + 1,
                                    ),
                                  ),
                                ),
                              if (lockOut < 1)
                                Transform.rotate(
                                  angle: shake,
                                  child: Transform.scale(
                                    scale: lockIn * (1 - lockOut * 0.6),
                                    child: Opacity(
                                      opacity: 1 - lockOut,
                                      child: _Circle(
                                        size: 120,
                                        color: SavvoColors.onCelebration
                                            .withValues(alpha: 0.14),
                                        child: Icon(
                                          _burst
                                              ? CupertinoIcons.lock_open_fill
                                              : CupertinoIcons.lock_fill,
                                          size: 54,
                                          color: SavvoColors.onCelebration,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              if (badge > 0)
                                Transform.scale(
                                  scale: badge,
                                  child: _Circle(
                                    size: 148,
                                    color: info.tint,
                                    child: Icon(
                                      info.icon,
                                      size: 68,
                                      color: SavvoColors.onTile,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SavvoSpacing.lg),
                        Transform.scale(
                          scale: 0.6 + 0.4 * title,
                          child: Opacity(
                            opacity: title.clamp(0.0, 1.0),
                            child: Text(
                              'Unlocked!',
                              style: SavvoText.largeTitle
                                  .copyWith(
                                    fontSize: 46,
                                    color: SavvoColors.mint,
                                  )
                                  .resolve(context),
                            ),
                          ),
                        ),
                        const SizedBox(height: SavvoSpacing.xs),
                        _Rise(
                          t: name,
                          child: Text(
                            info.title,
                            textAlign: TextAlign.center,
                            style: SavvoText.title
                                .copyWith(color: SavvoColors.onCelebration)
                                .resolve(context),
                          ),
                        ),
                        const SizedBox(height: SavvoSpacing.xs),
                        _Rise(
                          t: blurb,
                          child: Text(
                            info.blurb,
                            textAlign: TextAlign.center,
                            style: SavvoText.body.copyWith(
                              color: SavvoColors.onCelebration.withValues(
                                alpha: 0.75,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: SavvoSpacing.sm),
                        _Rise(
                          t: blurb,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: SavvoSpacing.sm,
                              vertical: SavvoSpacing.xxs,
                            ),
                            decoration: BoxDecoration(
                              color: SavvoColors.butter,
                              borderRadius: BorderRadius.circular(
                                SavvoRadius.pill,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  CupertinoIcons.bolt_fill,
                                  size: 14,
                                  color: SavvoColors.onTile,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  'Opened at ${info.xp} XP',
                                  style: SavvoText.caption.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: SavvoColors.onTile,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(flex: 4),
                        IgnorePointer(
                          ignoring: actions < 1,
                          child: Opacity(
                            opacity: actions,
                            child: Column(
                              children: [
                                SavvoButton(
                                  label: 'Try it',
                                  onPressed: () =>
                                      Navigator.of(context).pop(true),
                                ),
                                CupertinoButton(
                                  onPressed: () =>
                                      Navigator.of(context).pop(false),
                                  child: Text(
                                    'Later',
                                    style: SavvoText.body.copyWith(
                                      color: SavvoColors.onCelebration
                                          .withValues(alpha: 0.8),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: SavvoSpacing.md),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  const _Circle({required this.size, required this.color, required this.child});

  final double size;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    alignment: Alignment.center,
    child: child,
  );
}

/// Slides [child] up into place as [t] goes 0 → 1.
class _Rise extends StatelessWidget {
  const _Rise({required this.t, required this.child});

  final double t;
  final Widget child;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: t,
    child: Transform.translate(offset: Offset(0, 16 * (1 - t)), child: child),
  );
}

/// Soft light rays behind the badge.
class _RaysPainter extends CustomPainter {
  _RaysPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    const rays = 12;
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: 0.55), color.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    for (var i = 0; i < rays; i++) {
      final a = i * 2 * math.pi / rays;
      final path = Path()
        ..moveTo(c.dx, c.dy)
        ..lineTo(c.dx + r * math.cos(a - 0.11), c.dy + r * math.sin(a - 0.11))
        ..lineTo(c.dx + r * math.cos(a + 0.11), c.dy + r * math.sin(a + 0.11))
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_RaysPainter old) => old.color != color;
}
