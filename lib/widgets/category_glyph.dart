import 'package:flutter/cupertino.dart';

import '../core/theme/theme.dart';
import '../data/models/category.dart';

/// A category's icon in its own colour with nothing behind it, for list
/// rows. Pickers and detail pages use the bigger `CategoryTile`.
class CategoryGlyph extends StatelessWidget {
  /// Creates the icon for [category], [size] points tall.
  const CategoryGlyph({super.key, required this.category, this.size = 22});

  /// Category to show.
  final Category category;

  /// Icon size.
  final double size;

  @override
  Widget build(BuildContext context) => Icon(
    category.icon,
    size: size,
    semanticLabel: category.label,
    color: SavvoColors.strong(
      category.tileColor,
      CupertinoTheme.brightnessOf(context),
    ),
  );
}
