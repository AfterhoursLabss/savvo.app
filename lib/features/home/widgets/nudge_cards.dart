import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/theme.dart';
import '../../../widgets/category_tile.dart';
import '../nudges.dart';

/// "Savvo noticed": swipeable cards with what the app noticed about this
/// month (see [NudgeEngine]), with page dots. Hidden when there's nothing
/// to say.
class NudgeCards extends StatefulWidget {
  /// Creates the carousel for [nudges].
  const NudgeCards({super.key, required this.nudges});

  /// Messages to show, best first.
  final List<Nudge> nudges;

  @override
  State<NudgeCards> createState() => _NudgeCardsState();
}

class _NudgeCardsState extends State<NudgeCards> {
  final _controller = PageController(viewportFraction: 0.92);
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nudges = widget.nudges;
    if (nudges.isEmpty) return const SizedBox.shrink();
    final page = _page.clamp(0, nudges.length - 1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: SavvoSpacing.xs),
          child: Row(
            children: [
              Text(
                'Savvo noticed',
                style: SavvoText.sectionHeader.resolve(context),
              ),
              const Spacer(),
              Text(
                '${page + 1} of ${nudges.length}',
                style: SavvoText.caption.resolve(context),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 172,
          // Bleeds to the screen edges so the next card peeks in.
          child: OverflowBox(
            maxWidth: MediaQuery.sizeOf(context).width,
            child: PageView.builder(
              controller: _controller,
              padEnds: false,
              itemCount: nudges.length,
              onPageChanged: (i) {
                HapticFeedback.selectionClick();
                setState(() => _page = i);
              },
              itemBuilder: (context, i) => Padding(
                // Every tile keeps the page margin when it's the one in
                // view; the next one peeks in on the right.
                padding: const EdgeInsets.only(left: SavvoSpacing.lg),
                child: _NudgeCard(nudge: nudges[i]),
              ),
            ),
          ),
        ),
        const SizedBox(height: SavvoSpacing.xs),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < nudges.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == page ? 16 : 6,
                height: 6,
                decoration: BoxDecoration(
                  // The current dot takes its tile's accent colour.
                  color: i == page
                      ? _NudgeLook.of(nudges[i].kind).accent
                      : CupertinoDynamicColor.resolve(
                          SavvoColors.track,
                          context,
                        ),
                  borderRadius: BorderRadius.circular(SavvoRadius.pill),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// How each kind of nudge looks: its gradient, accent, icon and badge.
class _NudgeLook {
  const _NudgeLook._(this.gradient, this.accent, this.icon, this.badge);

  /// The look for [kind].
  factory _NudgeLook.of(NudgeKind kind) => switch (kind) {
    NudgeKind.headsUp => const _NudgeLook._(
      SavvoIllustration.headsUp,
      SavvoIllustration.headsUpAccent,
      CupertinoIcons.exclamationmark_triangle_fill,
      'HEADS UP',
    ),
    NudgeKind.win => const _NudgeLook._(
      SavvoIllustration.win,
      SavvoIllustration.winAccent,
      CupertinoIcons.hand_thumbsup_fill,
      'NICE!',
    ),
    NudgeKind.tip => const _NudgeLook._(
      SavvoIllustration.tip,
      SavvoIllustration.tipAccent,
      CupertinoIcons.lightbulb_fill,
      'TIP',
    ),
    NudgeKind.fun => const _NudgeLook._(
      SavvoIllustration.fun,
      SavvoIllustration.funAccent,
      CupertinoIcons.sparkles,
      'FUN FACT',
    ),
  };

  /// (light, dark) gradient stops.
  final (List<Color>, List<Color>) gradient;

  /// Strong colour for the badge and decoration.
  final Color accent;

  /// Big icon.
  final IconData icon;

  /// Badge text.
  final String badge;
}

/// One Savvo noticed tile, designed per kind by its gradient, badge and a
/// big faded icon: heads up (warm peach, warning sign), nice (mint, thumbs
/// up), tip (butter yellow, bulb), fun fact (lavender to sky, quote). The
/// icons pop in when the tile is first shown.
class _NudgeCard extends StatelessWidget {
  const _NudgeCard({required this.nudge});

  final Nudge nudge;

  @override
  Widget build(BuildContext context) {
    final look = _NudgeLook.of(nudge.kind);
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final ink = dark ? SavvoIllustration.inkDark : SavvoIllustration.inkLight;
    final soft = ink.withValues(alpha: 0.72);
    final accent = dark
        ? Color.lerp(look.accent, const Color(0xFFFFFFFF), 0.25)!
        : look.accent;

    return Semantics(
      container: true,
      label: '${nudge.kind.label}. ${nudge.title}. ${nudge.body}',
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(SavvoRadius.card + 4),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: dark ? look.gradient.$2 : look.gradient.$1,
            ),
          ),
          child: Stack(
            children: [
              // Big faded icon, bottom right: the tile's illustration.
              Positioned(
                right: -14,
                bottom: -18,
                child: _Pop(
                  child: Icon(
                    nudge.kind == NudgeKind.fun
                        ? CupertinoIcons.quote_bubble_fill
                        : look.icon,
                    size: 104,
                    color: accent.withValues(alpha: dark ? 0.22 : 0.16),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  SavvoSpacing.md,
                  SavvoSpacing.md,
                  SavvoSpacing.md,
                  SavvoSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _Pop(
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: accent,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              look.icon,
                              size: 16,
                              color: const Color(0xFFFFFFFF),
                            ),
                          ),
                        ),
                        const SizedBox(width: SavvoSpacing.xs),
                        Text(
                          look.badge,
                          style: SavvoText.caption.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                            color: accent,
                          ),
                        ),
                        const Spacer(),
                        if (nudge.category != null)
                          CategoryTile(category: nudge.category!, size: 28),
                      ],
                    ),
                    const SizedBox(height: SavvoSpacing.xs),
                    Text(
                      nudge.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: SavvoText.bodyStrong.copyWith(
                        fontSize: 16,
                        height: 1.25,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      nudge.body,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: SavvoText.caption.copyWith(
                        height: 1.3,
                        color: soft,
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

/// Springs its child from small to full size once, when first built.
class _Pop extends StatelessWidget {
  const _Pop({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0.6, end: 1),
    duration: const Duration(milliseconds: 520),
    curve: Curves.easeOutBack,
    builder: (context, v, c) => Transform.scale(scale: v, child: c),
    child: child,
  );
}
