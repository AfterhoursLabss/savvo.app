import 'package:flutter/cupertino.dart';

import '../core/theme/theme.dart';

/// A thin line between rows. Savvo separates things with rules and space,
/// not boxes.
class Rule extends StatelessWidget {
  /// Creates a rule, inset by [indent] on both sides.
  const Rule({super.key, this.indent = 0});

  /// Space left empty on each side.
  final double indent;

  @override
  Widget build(BuildContext context) => Container(
    height: 1,
    margin: EdgeInsets.symmetric(horizontal: indent),
    color: CupertinoDynamicColor.resolve(SavvoColors.rule, context),
  );
}

/// A list section with no card around it: a heading, rows with a [Rule]
/// between them and a quiet [footer]. Use it for every list in the app, with
/// `CupertinoListTile`s or any other row.
class RuledSection extends StatelessWidget {
  /// Creates the section.
  const RuledSection({
    super.key,
    this.header,
    this.footer,
    required this.children,
  });

  /// Heading, usually a [Text]; set in the display face.
  final Widget? header;

  /// Small note under the rows, usually a `SectionNote`.
  final Widget? footer;

  /// Rows, top to bottom.
  final List<Widget> children;

  // CupertinoListTile keeps 14 pt free on its right and the page margin is
  // 20; the difference goes here, so chevrons end where the rules do.
  static const _tileEnd = 14.0;

  @override
  Widget build(BuildContext context) {
    final header = this.header;
    final footer = this.footer;
    return Padding(
      padding: const EdgeInsets.only(top: SavvoSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (header != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SavvoSpacing.lg,
                SavvoSpacing.sm,
                SavvoSpacing.lg,
                SavvoSpacing.xs,
              ),
              child: Semantics(
                header: true,
                child: DefaultTextStyle.merge(
                  style: SavvoText.title.resolve(context),
                  child: header,
                ),
              ),
            ),
          for (final (i, child) in children.indexed) ...[
            // With no heading, the section above has already closed with one.
            if (i > 0 || header != null) const Rule(indent: SavvoSpacing.lg),
            Padding(
              padding: const EdgeInsets.only(right: SavvoSpacing.lg - _tileEnd),
              child: child,
            ),
          ],
          const Rule(indent: SavvoSpacing.lg),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SavvoSpacing.lg,
                SavvoSpacing.xs,
                SavvoSpacing.lg,
                0,
              ),
              child: footer,
            ),
        ],
      ),
    );
  }
}
