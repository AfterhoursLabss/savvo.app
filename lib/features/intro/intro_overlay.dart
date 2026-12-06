import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../widgets/savvo_mark.dart';
import '../../widgets/savvo_wordmark.dart';

/// Animated logo shown once at launch, on top of the app.
///
/// It picks up exactly where the native splash leaves off (same background,
/// same mark at the same size), then: the lower half of the mark dips and
/// springs back up (the tick rises), the "savvo | UPI expense tracker" wordmark and tagline rise
/// in, and finally the mark zooms toward the viewer while the overlay fades
/// to reveal Home. Tap to skip.
///
/// The app underneath is built (and loaded) during the animation, so the
/// reveal is instant.
class IntroOverlay extends StatefulWidget {
  /// Wraps [child]. When [enabled] is false the child is shown directly.
  const IntroOverlay({super.key, required this.child, this.enabled = true});

  /// The app.
  final Widget child;

  /// Whether to play the intro.
  final bool enabled;

  /// Total length of the intro.
  static const duration = Duration(milliseconds: 2400);

  @override
  State<IntroOverlay> createState() => _IntroOverlayState();
}

class _IntroOverlayState extends State<IntroOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late bool _done = !widget.enabled;

  // Timeline (fractions of [IntroOverlay.duration]).
  static const _rise = Interval(0.08, 0.42);
  static const _word = Interval(0.40, 0.66, curve: Curves.easeOutCubic);
  static const _tag = Interval(0.50, 0.74, curve: Curves.easeOutCubic);
  static const _exit = Interval(0.80, 1.0, curve: Curves.easeInCubic);

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: IntroOverlay.duration);
    if (!_done) {
      _c.forward().whenComplete(_finish);
      Future<void>.delayed(
        Duration(
          milliseconds: (IntroOverlay.duration.inMilliseconds * 0.20).round(),
        ),
        () {
          if (mounted && !_done) HapticFeedback.lightImpact();
        },
      );
    }
  }

  void _finish() {
    if (mounted) setState(() => _done = true);
  }

  void _skip() {
    if (_c.value < _exit.begin) {
      _c.animateTo(1, duration: const Duration(milliseconds: 280));
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.child;
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final bg = dark ? const Color(0xFF1C1C1E) : SavvoColors.mint;
    final ink = dark ? const Color(0xFFFFFFFF) : const Color(0xFF0F3D2E);

    return Stack(
      textDirection: TextDirection.ltr,
      fit: StackFit.expand,
      children: [
        widget.child,
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _skip,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final t = _c.value;
              final exit = _exit.transform(t);
              final word = _word.transform(t);
              final tag = _tag.transform(t);
              return Opacity(
                opacity: 1 - exit,
                child: ColoredBox(
                  color: bg,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Rises a little as the wordmark appears, so the
                        // group stays centred.
                        Transform.translate(
                          offset: Offset(0, 28 * (1 - word)),
                          child: Transform.scale(
                            scale: 1 + 2.2 * exit,
                            child: SavvoMark(
                              size: 128,
                              drop: savvoMarkDrop(_rise.transform(t)),
                              onMint: !dark,
                            ),
                          ),
                        ),
                        Opacity(
                          opacity: word * (1 - exit),
                          child: Transform.translate(
                            offset: Offset(0, 16 * (1 - word)),
                            child: SavvoWordmark(
                              size: 40,
                              color: ink,
                              accent: dark
                                  ? SavvoColors.mint
                                  : SavvoColors.deepMint.color,
                            ),
                          ),
                        ),
                        const SizedBox(height: SavvoSpacing.sm),
                        Opacity(
                          opacity: tag * (1 - exit),
                          child: Transform.translate(
                            offset: Offset(0, 12 * (1 - tag)),
                            child: Text(
                              AppStrings.appTagline,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: ink.withValues(alpha: 0.75),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
