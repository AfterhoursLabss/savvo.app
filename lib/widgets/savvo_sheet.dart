import 'package:flutter/cupertino.dart';

import '../core/theme/theme.dart';
import 'ruled_section.dart';
import 'savvo_button.dart';

/// Every popup in Savvo: a panel from the bottom with a heading, what it's
/// about and its buttons, which stay in reach while the rest scrolls. Show it
/// with `showCupertinoModalPopup`; for a question or a wheel use [askSheet]
/// and [showWheelSheet].
///
/// It closes by pulling its heading down or tapping outside, both of which
/// change nothing. It makes room for the keyboard itself.
class SavvoSheet extends StatefulWidget {
  /// Creates the sheet around [child].
  const SavvoSheet({
    super.key,
    required this.title,
    this.leading,
    this.trailing,
    this.message,
    this.actions = const [],
    this.inset = SavvoSpacing.lg,
    this.child,
  });

  /// Heading.
  final String title;

  /// Small picture before the heading, e.g. a category tile.
  final Widget? leading;

  /// Control at the end of the heading's line.
  final Widget? trailing;

  /// A sentence or two under the heading.
  final String? message;

  /// Buttons under the content, the main one first.
  final List<Widget> actions;

  /// Space left and right of [child]; the heading keeps the page margin.
  final double inset;

  /// The content.
  final Widget? child;

  /// Widest it gets, on tablets and unfolded phones.
  static const double maxWidth = 560;

  @override
  State<SavvoSheet> createState() => _SavvoSheetState();
}

class _SavvoSheetState extends State<SavvoSheet> {
  /// Pulled further than this, or flicked faster, it closes.
  static const _closeDistance = 90.0;
  static const _closeSpeed = 700.0;

  double _pulled = 0;
  bool _pulling = false;

  void _release(DragEndDetails d) {
    if (_pulled > _closeDistance || (d.primaryVelocity ?? 0) > _closeSpeed) {
      Navigator.of(context).maybePop();
      return;
    }
    _settle();
  }

  void _settle() => setState(() {
    _pulling = false;
    _pulled = 0;
  });

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    final child = widget.child;
    final leading = widget.leading;
    final trailing = widget.trailing;

    final heading = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: (_) => _pulling = true,
      onVerticalDragUpdate: (d) => setState(
        () => _pulled = (_pulled + d.delta.dy).clamp(0, double.infinity),
      ),
      onVerticalDragEnd: _release,
      onVerticalDragCancel: _settle,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: SavvoSpacing.xs),
          const _Grabber(),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              SavvoSpacing.lg,
              SavvoSpacing.xs,
              SavvoSpacing.lg,
              0,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: SavvoSpacing.minTapTarget,
              ),
              child: Row(
                children: [
                  if (leading != null) ...[
                    leading,
                    const SizedBox(width: SavvoSpacing.sm),
                  ],
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        widget.title,
                        style: SavvoText.title.resolve(context),
                      ),
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: SavvoSpacing.sm),
                    trailing,
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );

    final panel = Container(
      constraints: BoxConstraints(
        maxWidth: SavvoSheet.maxWidth,
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      decoration: BoxDecoration(
        color: CupertinoDynamicColor.resolve(SavvoColors.background, context),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(SavvoRadius.sheet),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            heading,
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (message != null)
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          SavvoSpacing.lg,
                          leading == null ? SavvoSpacing.xxs : SavvoSpacing.sm,
                          SavvoSpacing.lg,
                          0,
                        ),
                        child: Text(
                          message,
                          style: SavvoText.secondary.resolve(context),
                        ),
                      ),
                    if (child != null)
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          widget.inset,
                          SavvoSpacing.md,
                          widget.inset,
                          0,
                        ),
                        child: child,
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SavvoSpacing.lg,
                SavvoSpacing.lg,
                SavvoSpacing.lg,
                SavvoSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: widget.actions,
              ),
            ),
          ],
        ),
      ),
    );

    // Follows the finger, and slides back when it's let go early.
    return TweenAnimationBuilder<double>(
      tween: Tween(end: _pulled),
      duration: _pulling ? Duration.zero : const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (context, pulled, child) =>
          Transform.translate(offset: Offset(0, pulled), child: child),
      child: panel,
    );
  }
}

/// The short bar that says a sheet can be pulled down.
class _Grabber extends StatelessWidget {
  const _Grabber();

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 36,
      height: 5,
      decoration: BoxDecoration(
        color: CupertinoDynamicColor.resolve(SavvoColors.track, context),
        borderRadius: BorderRadius.circular(SavvoRadius.pill),
      ),
    ),
  );
}

/// The quiet choice under a sheet's main button: "Not now", "Remove".
class SheetTextButton extends StatelessWidget {
  /// Creates the button.
  const SheetTextButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  /// Text on it.
  final String label;

  /// Called on tap.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: SavvoSpacing.xxs),
    child: CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onPressed,
      child: Text(
        label,
        style: SavvoText.body
            .copyWith(color: SavvoColors.inkSecondary)
            .resolve(context),
      ),
    ),
  );
}

/// One line of an [askSheet]: something to know, or a step to take.
class SheetPoint {
  /// Something to know, with an [icon].
  const SheetPoint(this.text, {required IconData this.icon});

  /// Something to do; steps are numbered in order.
  const SheetPoint.step(this.text) : icon = null;

  /// What it says.
  final String text;

  /// Its icon; null for a numbered step.
  final IconData? icon;
}

/// Asks a question in a [SavvoSheet]. True only for [yes]: [no], tapping
/// outside and pulling it down all answer false. Leave [no] out (null) when
/// there's only something to read.
Future<bool> askSheet(
  BuildContext context, {
  required String title,
  String? message,
  List<SheetPoint> points = const [],
  String? note,
  required String yes,
  String? no = 'Not now',
}) async {
  final answer = await showCupertinoModalPopup<bool>(
    context: context,
    builder: (context) => SavvoSheet(
      title: title,
      message: message,
      actions: [
        SavvoButton(
          label: yes,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        if (no != null)
          SheetTextButton(
            label: no,
            onPressed: () => Navigator.of(context).pop(false),
          ),
      ],
      child: points.isEmpty && note == null
          ? null
          : _Points(points: points, note: note),
    ),
  );
  return answer ?? false;
}

class _Points extends StatelessWidget {
  const _Points({required this.points, this.note});

  final List<SheetPoint> points;
  final String? note;

  /// Column the icons and numbers sit in.
  static const _lead = 24.0;

  @override
  Widget build(BuildContext context) {
    final accent = CupertinoDynamicColor.resolve(SavvoColors.deepMint, context);
    final note = this.note;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, p) in points.indexed) ...[
          const Rule(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: SavvoSpacing.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: _lead,
                  child: p.icon == null
                      ? Text(
                          '${i + 1}',
                          style: SavvoText.title
                              .copyWith(color: SavvoColors.deepMint, height: 1)
                              .resolve(context),
                        )
                      : Icon(p.icon, size: 20, color: accent),
                ),
                const SizedBox(width: SavvoSpacing.sm),
                Expanded(
                  child: Text(p.text, style: SavvoText.body.resolve(context)),
                ),
              ],
            ),
          ),
        ],
        if (points.isNotEmpty) const Rule(),
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(top: SavvoSpacing.sm),
            child: Text(note, style: SavvoText.secondary.resolve(context)),
          ),
      ],
    );
  }
}

/// Picks a value on a wheel in a [SavvoSheet]: the value when [action] is
/// tapped, null when the sheet is closed any other way. [wheel] builds the
/// picker and reports every value it stops at; give it [WheelRules] as its
/// selection overlay.
Future<T?> showWheelSheet<T extends Object>(
  BuildContext context, {
  required String title,
  String? message,
  required T initial,
  String action = 'Done',
  required Widget Function(BuildContext context, ValueChanged<T> onChanged)
  wheel,
}) {
  var picked = initial;
  return showCupertinoModalPopup<T>(
    context: context,
    builder: (context) => SavvoSheet(
      title: title,
      message: message,
      inset: SavvoSpacing.xs,
      actions: [
        SavvoButton(
          label: action,
          onPressed: () => Navigator.of(context).pop(picked),
        ),
      ],
      child: wheel(context, (v) => picked = v),
    ),
  );
}

/// Height of one wheel in a [showWheelSheet].
const double sheetWheelHeight = 180;

/// Marks the chosen row of a wheel with a [Rule] above and below, in place of
/// the grey box.
class WheelRules extends StatelessWidget {
  /// Creates the marks.
  const WheelRules({super.key});

  /// As a date picker's `selectionOverlayBuilder`: the same in every column.
  static Widget column(
    BuildContext context, {
    required int columnCount,
    required int selectedIndex,
  }) => const WheelRules();

  @override
  Widget build(BuildContext context) => const IgnorePointer(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [Rule(), Rule()],
    ),
  );
}
