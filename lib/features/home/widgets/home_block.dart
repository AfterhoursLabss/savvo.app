import 'package:flutter/cupertino.dart';

import '../../../core/theme/theme.dart';
import '../../../widgets/pressable.dart';
import '../../../widgets/ruled_section.dart';

/// Something on Home that asks for an answer (a missed payment, an unlock,
/// the quests): a [Rule] and space, no box.
class HomeBlock extends StatelessWidget {
  /// Creates the block around [child].
  const HomeBlock({super.key, required this.child});

  /// Content.
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Rule(),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: SavvoSpacing.lg),
        child: child,
      ),
    ],
  );
}

/// One line on Home: a label with a value on the right, or a link in Deep
/// Mint with a chevron when it has an [onTap].
class HomeLine extends StatelessWidget {
  /// Creates the line.
  const HomeLine({super.key, required this.label, this.value, this.onTap});

  /// Text on the left.
  final String label;

  /// Amount on the right, in Deep Mint.
  final String? value;

  /// Called on tap.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final accent = CupertinoDynamicColor.resolve(SavvoColors.deepMint, context);
    final strong = SavvoText.bodyStrong.copyWith(color: accent);
    final value = this.value;
    return Pressable(
      onTap: onTap,
      pressedScale: 0.99,
      child: Semantics(
        button: onTap != null,
        child: Column(
          children: [
            const Rule(),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: onTap == null
                          ? SavvoText.body.resolve(context)
                          : strong,
                    ),
                  ),
                  if (value != null) Text(value, style: strong),
                  if (onTap != null)
                    Icon(CupertinoIcons.chevron_right, size: 16, color: accent),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
