import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../core/strings.dart';
import '../../core/theme/theme.dart';
import '../../data/app_scope.dart';
import '../../data/settings_store.dart';
import '../../widgets/savvo_mark.dart';
import '../../widgets/savvo_wordmark.dart';
import '../../widgets/skyline.dart';
import '../tour/tour_keys.dart';
import 'launch_keys.dart';

/// The loading screen: a sunrise over the user's own month, shown once at
/// launch on top of the app.
///
/// It picks up exactly where the native splash leaves off (same background,
/// same mark at the same size): the mark dips behind the horizon as the days
/// of this month rise as a skyline, then comes up over it like the sun, with
/// the name above and the tagline on the street. At the end the picture
/// shrinks onto Home, where the same skyline stands and the mark becomes the
/// logo in the corner. Before there's a Home (first run) it simply fades.
/// Tap to skip.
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
  static const duration = Duration(milliseconds: 2500);

  @override
  State<IntroOverlay> createState() => _IntroOverlayState();
}

class _IntroOverlayState extends State<IntroOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late bool _done = !widget.enabled;

  /// Where Home's skyline and logo are, found as the picture starts to
  /// leave; null when Home isn't there.
  Rect? _homeSkyline;
  Rect? _homeLogo;
  bool _looked = false;

  // Timeline (fractions of [IntroOverlay.duration]).
  static const _street = Interval(0, 0.20, curve: Curves.easeOutCubic);
  static const _city = Interval(0.04, 0.54);
  static const _dip = Interval(0.03, 0.20, curve: Curves.easeInOut);
  static const _sunrise = Interval(0.20, 0.56, curve: Curves.easeOutCubic);
  static const _tick = Interval(0.30, 0.60);
  static const _word = Interval(0.38, 0.60, curve: Curves.easeOutCubic);
  static const _tag = Interval(0.48, 0.66, curve: Curves.easeOutCubic);
  static const _exit = Interval(0.76, 1);

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: IntroOverlay.duration)
      ..addListener(_lookForHome);
    if (_done) return;
    // With animations off: the finished picture for a moment, then the app.
    final still = WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .disableAnimations;
    _c.forward(from: still ? _tag.end : 0).whenComplete(_finish);
    if (still) return;
    Future<void>.delayed(IntroOverlay.duration * _sunrise.begin, () {
      if (mounted && !_done) HapticFeedback.lightImpact();
    });
  }

  /// Measures between frames, when everything has its place.
  void _lookForHome() {
    if (_looked || _c.value < _exit.begin) return;
    _looked = true;
    Rect? rectOf(GlobalKey key) {
      final box = key.currentContext?.findRenderObject();
      return box is RenderBox && box.hasSize
          ? box.localToGlobal(Offset.zero) & box.size
          : null;
    }

    _homeSkyline = rectOf(TourKeys.summary);
    _homeLogo = rectOf(LaunchKeys.logo);
  }

  void _finish() {
    if (mounted) setState(() => _done = true);
  }

  void _skip() {
    if (_c.value < _exit.begin) {
      _c
          .animateTo(1, duration: const Duration(milliseconds: 420))
          .whenComplete(_finish);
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
    final store = AppScope.of(context);
    final cycle = SettingsScope.of(context).cycle;
    final city = SkylineData.forBrand(
      store.spendByDay(cycle.startOf(store.now), cycle.endOf(store.now)),
      store.now,
    );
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
            builder: (context, _) => _Sunrise(
              city: city,
              street: _street.transform(_c.value),
              cityUp: _city.transform(_c.value),
              dip: _dip.transform(_c.value),
              sunrise: _sunrise.transform(_c.value),
              tick: savvoMarkDrop(_tick.transform(_c.value)),
              word: _word.transform(_c.value),
              tag: _tag.transform(_c.value),
              exit: _exit.transform(_c.value),
              homeSkyline: city == SkylineData.plain ? null : _homeSkyline,
              homeLogo: _homeLogo,
            ),
          ),
        ),
      ],
    );
  }
}

/// One moment of the loading screen; every step runs from 0 to 1.
class _Sunrise extends StatelessWidget {
  const _Sunrise({
    required this.city,
    required this.street,
    required this.cityUp,
    required this.dip,
    required this.sunrise,
    required this.tick,
    required this.word,
    required this.tag,
    required this.exit,
    required this.homeSkyline,
    required this.homeLogo,
  });

  final SkylineData city;
  final double street, cityUp, dip, sunrise, tick, word, tag, exit;
  final Rect? homeSkyline, homeLogo;

  /// Diameter of the mark on the native splash.
  static const _splashMark = 128.0;

  static double _mix(double a, double b, double t) => lerpDouble(a, b, t)!;

  @override
  Widget build(BuildContext context) {
    Color c(Color color) => CupertinoDynamicColor.resolve(color, context);
    final size = MediaQuery.sizeOf(context);
    final inset = MediaQuery.viewPaddingOf(context).bottom;
    final w = size.width, h = size.height;

    // The picture shrinks onto Home's skyline, or fades when there's none.
    final home = homeSkyline;
    // It has to be in place before it goes, or the buildings show double.
    final settle = home == null
        ? 0.0
        : const Interval(0, 0.8, curve: Curves.easeInOutCubic).transform(exit);
    final fade = home == null
        ? Curves.easeInCubic.transform(exit)
        : const Interval(0.8, 1).transform(exit);

    final streetFull = (58 + inset) * street;
    final streetH = streetFull * (1 - settle);
    final ground = _mix(h - streetFull, home?.bottom ?? 0, settle);
    final cityH = math.min(h * 0.36, 340.0);
    final cityNow = _mix(cityH, home?.height ?? 0, settle);

    final sun = math.min(w * 0.56, 260.0);
    final over = h - (58 + inset) - cityH * 0.94;
    final logo = homeLogo;
    var centre = Offset(w / 2, _mix(h / 2, over + sun * 0.42, dip));
    centre = Offset.lerp(centre, Offset(w / 2, over), sunrise)!;
    var mark = _mix(_splashMark, sun, math.max(dip * 0.4, sunrise));
    if (home != null && logo != null) {
      centre = Offset.lerp(centre, logo.center, settle)!;
      mark = _mix(mark, logo.width, settle);
    }
    final words = (1 - exit * 3).clamp(0.0, 1.0);

    return Opacity(
      opacity: 1 - fade,
      child: ClipRect(
        clipper: _Above(ground + streetH),
        child: ColoredBox(
          color: c(SavvoColors.sky),
          child: Stack(
            children: [
              Positioned(
                left: centre.dx - mark / 2,
                top: centre.dy - mark / 2,
                child: SavvoMark(size: mark, drop: tick, onSky: true),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: ground - cityNow,
                height: cityNow,
                child: CustomPaint(
                  painter: SkylinePainter.of(context, city, t: cityUp),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: ground,
                height: streetH,
                child: ColoredBox(color: c(SavvoColors.street)),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: h * 0.16 + 18 * (1 - word),
                child: Opacity(
                  opacity: word * words,
                  child: Center(
                    child: SavvoWordmark(
                      size: math.min(w * 0.255, 120),
                      color: c(SavvoColors.onSky),
                      accent: c(SavvoColors.onSkySecondary),
                      stacked: true,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: SavvoSpacing.lg,
                right: SavvoSpacing.lg,
                top: ground + 19,
                child: Opacity(
                  opacity: tag * words,
                  child: Text(
                    AppStrings.appTagline,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: SavvoText.secondary.copyWith(
                      color: SavvoColors.onStreet,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows only what's above [bottom], so the app appears from below.
class _Above extends CustomClipper<Rect> {
  const _Above(this.bottom);

  final double bottom;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(0, 0, size.width, bottom);

  @override
  bool shouldReclip(_Above old) => old.bottom != bottom;
}
