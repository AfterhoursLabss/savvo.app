import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/theme.dart';
import '../../../data/app_scope.dart';
import '../../../widgets/ruled_section.dart';
import '../../share/share_screen.dart';
import '../noticed_card.dart';
import '../nudge_picture.dart';
import '../nudges.dart';
import 'nudge_scene.dart';

/// "Savvo noticed": what the app noticed about this month (see
/// [NudgeEngine]), as a row of cards to swipe through. Each has a drawing
/// made from its own figures. Hidden when there's nothing to say.
///
/// Runs to the edges of the screen, so give it the full width.
class Noticed extends StatefulWidget {
  /// Creates the section for [nudges].
  const Noticed({super.key, required this.nudges});

  /// Messages to show, best first.
  final List<Nudge> nudges;

  @override
  State<Noticed> createState() => _NoticedState();
}

class _NoticedState extends State<Noticed> {
  final _scroll = ScrollController();
  final _page = ValueNotifier(0);

  /// Distance from one card to the next.
  double _step = 1;

  static const _gap = SavvoSpacing.sm;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _page.dispose();
    super.dispose();
  }

  void _onScroll() {
    final p = _scroll.position;
    final last = widget.nudges.length - 1;
    // The last card stops at the right edge, short of its own step.
    final page = p.pixels >= p.maxScrollExtent - 1
        ? last
        : (p.pixels / _step).round().clamp(0, last);
    if (page == _page.value) return;
    _page.value = page;
    HapticFeedback.selectionClick();
  }

  void _goTo(int i) => _scroll.animateTo(
    math.min(i * _step, _scroll.position.maxScrollExtent),
    duration: const Duration(milliseconds: 360),
    curve: Curves.easeOutCubic,
  );

  @override
  Widget build(BuildContext context) {
    final nudges = widget.nudges;
    if (nudges.isEmpty) return const SizedBox.shrink();
    final several = nudges.length > 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Rule(indent: SavvoSpacing.lg),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            SavvoSpacing.lg,
            SavvoSpacing.lg,
            SavvoSpacing.lg,
            SavvoSpacing.sm,
          ),
          child: Semantics(
            header: true,
            child: Text(
              'Savvo noticed',
              style: SavvoText.title.resolve(context),
            ),
          ),
        ),
        LayoutBuilder(
          builder: (context, box) {
            // The next card peeks in, so it's plain there are more.
            final width = math.min(
              box.maxWidth - SavvoSpacing.lg * 2 - (several ? 28 : 0),
              360.0,
            );
            _step = width + _gap;
            return SingleChildScrollView(
              controller: _scroll,
              scrollDirection: Axis.horizontal,
              physics: _CardPhysics(step: _step),
              padding: const EdgeInsets.symmetric(horizontal: SavvoSpacing.lg),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, n) in nudges.indexed) ...[
                      if (i > 0) const SizedBox(width: _gap),
                      SizedBox(
                        width: width,
                        child: GestureDetector(
                          excludeFromSemantics: true,
                          onTap: several ? () => _goTo(i) : null,
                          child: _NudgeCard(key: ValueKey(n.id), nudge: n),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
        if (several)
          ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.only(top: SavvoSpacing.sm),
              child: ValueListenableBuilder(
                valueListenable: _page,
                builder: (context, page, _) =>
                    _Buildings(count: nudges.length, current: page),
              ),
            ),
          ),
      ],
    );
  }
}

/// Which card is showing: a tiny skyline with one building standing out.
class _Buildings extends StatelessWidget {
  const _Buildings({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 16,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 2.5),
            width: 7,
            height: i == current ? 16 : 9,
            color: CupertinoDynamicColor.resolve(
              i == current ? SavvoColors.deepMint : SavvoColors.track,
              context,
            ),
          ),
      ],
    ),
  );
}

class _NudgeCard extends StatelessWidget {
  const _NudgeCard({super.key, required this.nudge});

  final Nudge nudge;

  @override
  Widget build(BuildContext context) {
    final colors = SavvoScene.resolve(nudge.kind.palette, context);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: '${nudge.kind.label}. ${nudge.title}. ${nudge.body}',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(SavvoRadius.sheet),
        child: ColoredBox(
          color: colors.background,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ExcludeSemantics(
                child: _Scene(picture: nudge.picture, colors: colors),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  SavvoSpacing.lg,
                  SavvoSpacing.md,
                  SavvoSpacing.lg,
                  SavvoSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: ExcludeSemantics(
                            child: Text(
                              nudge.title,
                              style: SavvoText.title
                                  .copyWith(color: colors.ink)
                                  .resolve(context),
                            ),
                          ),
                        ),
                        _ShareButton(nudge: nudge, color: colors.ink),
                      ],
                    ),
                    const SizedBox(height: SavvoSpacing.xxs + 2),
                    ExcludeSemantics(
                      child: Text(
                        nudge.body,
                        style: SavvoText.secondary
                            .copyWith(color: colors.inkSecondary)
                            .resolve(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens the card as a picture to post.
class _ShareButton extends StatelessWidget {
  const _ShareButton({required this.nudge, required this.color});

  final Nudge nudge;
  final Color color;

  @override
  Widget build(BuildContext context) => Transform.translate(
    // Lines the icon up with the title and the card's margin; the space to
    // tap runs past both.
    offset: const Offset(12, -9),
    child: CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: const Size.square(SavvoSpacing.minTapTarget),
      onPressed: () => ShareScreen.open(
        context,
        card: NoticedCard(nudge, month: AppScope.read(context).now),
        title: 'Savvo noticed',
      ),
      child: Icon(
        CupertinoIcons.share,
        size: 20,
        color: color,
        semanticLabel: 'Share this',
      ),
    ),
  );
}

/// The drawing, building itself the first time it comes into view.
class _Scene extends StatefulWidget {
  const _Scene({required this.picture, required this.colors});

  final NudgePicture picture;
  final SavvoScene colors;

  @override
  State<_Scene> createState() => _SceneState();
}

class _SceneState extends State<_Scene> with SingleTickerProviderStateMixin {
  late final AnimationController _build = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  /// The deck and the page: moving either may bring the drawing into view.
  List<ScrollPosition> _watched = const [];
  bool _checking = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _unwatch();
    if (MediaQuery.disableAnimationsOf(context)) {
      _build.value = 1;
    } else if (_build.isDismissed) {
      _watched = [
        for (final axis in Axis.values)
          ?Scrollable.maybeOf(context, axis: axis)?.position,
      ];
      for (final p in _watched) {
        p.addListener(_check);
      }
      _check();
    }
  }

  void _unwatch() {
    for (final p in _watched) {
      p.removeListener(_check);
    }
    _watched = const [];
  }

  /// Looks after the frame, when everything has its place.
  void _check() {
    if (_checking) return;
    _checking = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checking = false;
      if (!mounted || !_build.isDismissed) return;
      final box = context.findRenderObject()! as RenderBox;
      final middle = box.localToGlobal(box.size.center(Offset.zero));
      if ((Offset.zero & MediaQuery.sizeOf(context)).contains(middle)) {
        _unwatch();
        _build.forward();
      }
    });
  }

  @override
  void dispose() {
    _unwatch();
    _build.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = DefaultTextStyle.of(
      context,
    ).style.copyWith(fontWeight: FontWeight.w600, height: 1);
    final display = SavvoText.title.copyWith(height: 1).resolve(context);
    return AspectRatio(
      aspectRatio: NudgeScenePainter.aspectRatio,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _build,
          builder: (context, _) => CustomPaint(
            painter: NudgeScenePainter(
              picture: widget.picture,
              colors: widget.colors,
              t: _build.value,
              label: label,
              display: display,
            ),
          ),
        ),
      ),
    );
  }
}

/// Lets go of the deck on a card, never between two.
class _CardPhysics extends ScrollPhysics {
  const _CardPhysics({required this.step, super.parent});

  final double step;

  @override
  _CardPhysics applyTo(ScrollPhysics? ancestor) =>
      _CardPhysics(step: step, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (position.outOfRange) {
      return super.createBallisticSimulation(position, velocity);
    }
    final tolerance = toleranceFor(position);
    var page = position.pixels / step;
    if (velocity.abs() > tolerance.velocity) page += velocity > 0 ? 0.5 : -0.5;
    final target = (page.roundToDouble() * step).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((target - position.pixels).abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      target,
      velocity,
      tolerance: tolerance,
    );
  }

  @override
  bool get allowImplicitScrolling => false;
}
