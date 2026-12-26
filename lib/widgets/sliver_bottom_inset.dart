import 'package:flutter/cupertino.dart';

import '../core/theme/theme.dart';

/// Empty space at the end of a [CustomScrollView] so the last item can
/// scroll clear of the floating tab bar (and the home indicator).
///
/// Put it last in every tab screen's `slivers`.
class SliverBottomInset extends StatelessWidget {
  /// Creates the inset.
  const SliverBottomInset({super.key, this.color});

  /// Colour behind the tab bar, when the page ends in a picture. Defaults to
  /// the page's.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Container(
        height: MediaQuery.paddingOf(context).bottom + SavvoSpacing.md,
        color: color == null
            ? null
            : CupertinoDynamicColor.resolve(color!, context),
      ),
    );
  }
}
