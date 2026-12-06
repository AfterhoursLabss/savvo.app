import 'package:flutter/cupertino.dart';

import '../core/theme/theme.dart';
import '../data/models/category.dart';

/// Rounded pastel square with the category's icon, used at the start of
/// transaction rows and in category pickers.
class CategoryTile extends StatelessWidget {
  /// Creates a tile for [category], [size] points on each side.
  const CategoryTile({super.key, required this.category, this.size = 36});

  /// Category to show.
  final Category category;

  /// Edge length in points.
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: category.label,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: category.tileColor,
          borderRadius: BorderRadius.circular(SavvoRadius.sm),
        ),
        child: Icon(category.icon, size: size * 0.5, color: SavvoColors.onTile),
      ),
    );
  }
}
