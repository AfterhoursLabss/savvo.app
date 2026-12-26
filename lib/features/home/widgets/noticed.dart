import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/theme.dart';
import '../nudges.dart';

/// "Savvo noticed": what the app noticed about this month (see
/// [NudgeEngine]), one plain statement at a time. Swipe or tap Next for the
/// others. Hidden when there's nothing to say.
class Noticed extends StatefulWidget {
  /// Creates the section for [nudges].
  const Noticed({super.key, required this.nudges});

  /// Messages to show, best first.
  final List<Nudge> nudges;

  @override
  State<Noticed> createState() => _NoticedState();
}

class _NoticedState extends State<Noticed> {
  int _index = 0;

  void _go(int by) {
    HapticFeedback.selectionClick();
    // Dart's % is never negative here, so this wraps both ways.
    setState(() => _index = (_index + by) % widget.nudges.length);
  }

  @override
  Widget build(BuildContext context) {
    final nudges = widget.nudges;
    if (nudges.isEmpty) return const SizedBox.shrink();
    final at = _index.clamp(0, nudges.length - 1);
    final several = nudges.length > 1;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragEnd: !several
          ? null
          : (d) {
              final v = d.primaryVelocity ?? 0;
              if (v.abs() > 80) _go(v < 0 ? 1 : -1);
            },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  several
                      ? 'Savvo noticed, ${at + 1} of ${nudges.length}'
                      : 'Savvo noticed',
                  style: SavvoText.caption.resolve(context),
                ),
              ),
              if (several)
                CupertinoButton(
                  padding: const EdgeInsets.only(left: SavvoSpacing.md),
                  minimumSize: const Size.square(SavvoSpacing.minTapTarget),
                  onPressed: () => _go(1),
                  child: Text(
                    'Next',
                    style: SavvoText.secondary
                        .copyWith(
                          color: SavvoColors.deepMint,
                          fontWeight: FontWeight.w600,
                        )
                        .resolve(context),
                  ),
                )
              else
                const SizedBox(height: SavvoSpacing.minTapTarget),
            ],
          ),
          // All of them, one visible: the section keeps the height of the
          // longest, so the list below never jumps.
          Stack(
            children: [
              for (final (i, n) in nudges.indexed)
                IgnorePointer(
                  ignoring: i != at,
                  child: ExcludeSemantics(
                    excluding: i != at,
                    child: AnimatedOpacity(
                      key: ValueKey(n.id),
                      opacity: i == at ? 1 : 0,
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOut,
                      child: AnimatedSlide(
                        offset: Offset(i == at ? 0 : 0.04, 0),
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                        child: _Statement(nudge: n),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Statement extends StatelessWidget {
  const _Statement({required this.nudge});

  final Nudge nudge;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: '${nudge.kind.label}. ${nudge.title}. ${nudge.body}',
    excludeSemantics: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(nudge.title, style: SavvoText.statement.resolve(context)),
        const SizedBox(height: SavvoSpacing.xs),
        Text(nudge.body, style: SavvoText.secondary.resolve(context)),
      ],
    ),
  );
}
