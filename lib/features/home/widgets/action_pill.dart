import 'package:flutter/cupertino.dart';

import '../../../core/theme/theme.dart';
import '../../../widgets/pressable.dart';

/// A rounded pill button for the choices on Home's question cards
/// ("Add as expense", "Ignore").
class ActionPill extends StatelessWidget {
  /// Creates a pill.
  const ActionPill({
    super.key,
    required this.label,
    required this.fill,
    required this.ink,
    required this.onTap,
  });

  /// Text on the pill.
  final String label;

  /// Background (already resolved).
  final Color fill;

  /// Text colour (already resolved).
  final Color ink;

  /// Called on tap.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    child: Semantics(
      button: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: SavvoSpacing.minTapTarget),
        padding: const EdgeInsets.symmetric(horizontal: SavvoSpacing.md),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(SavvoRadius.pill),
        ),
        // Hug the label (a Container alignment would fill the row).
        child: Align(
          widthFactor: 1,
          child: Text(
            label,
            style: SavvoText.caption
                .copyWith(color: ink, fontWeight: FontWeight.w600)
                .resolve(context),
          ),
        ),
      ),
    ),
  );
}
