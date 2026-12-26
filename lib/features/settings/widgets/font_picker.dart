import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/theme.dart';
import '../../../data/settings_store.dart';
import '../../../widgets/pressable.dart';
import '../../../widgets/theme_reveal.dart';

/// Two cards, "Savvo" and "System", each written in its own font so you
/// see the difference before choosing. Switching uses the same circular
/// reveal as the appearance picker.
class FontPicker extends StatelessWidget {
  /// Creates the picker.
  const FontPicker({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    return Padding(
      padding: const EdgeInsets.all(SavvoSpacing.md),
      child: Row(
        children: [
          for (final (i, font) in AppFont.values.indexed) ...[
            if (i > 0) const SizedBox(width: SavvoSpacing.sm),
            Expanded(
              child: _FontCard(
                font: font,
                selected: settings.font == font,
                onTap: (origin) {
                  if (settings.font == font) return;
                  HapticFeedback.selectionClick();
                  ThemeReveal.of(
                    context,
                  ).run(() => settings.setFont(font), origin: origin);
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FontCard extends StatelessWidget {
  const _FontCard({
    required this.font,
    required this.selected,
    required this.onTap,
  });

  final AppFont font;
  final bool selected;
  final ValueChanged<Offset> onTap;

  @override
  Widget build(BuildContext context) {
    final accent = CupertinoDynamicColor.resolve(SavvoColors.deepMint, context);
    final track = CupertinoDynamicColor.resolve(SavvoColors.track, context);
    // Each card in its own font, whichever one the app is using now.
    const systemFamily = 'CupertinoSystemText';
    TextStyle inFont(TextStyle s) =>
        s.copyWith(fontFamily: font.family ?? systemFamily).resolve(context);
    final sample = SavvoText.largeTitle.copyWith(
      color: SavvoColors.ink.resolveFrom(context),
    );

    return Semantics(
      button: true,
      selected: selected,
      label: '${font.label} text style',
      excludeSemantics: true,
      child: Builder(
        builder: (context) => Pressable(
          haptic: false,
          onTap: () {
            final box = context.findRenderObject() as RenderBox?;
            onTap(
              box == null
                  ? Offset.zero
                  : box.localToGlobal(box.size.center(Offset.zero)),
            );
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.all(SavvoSpacing.sm),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(SavvoRadius.card),
              border: Border.all(
                color: selected ? accent : track,
                width: selected ? 2.5 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Aa',
                      style: font == AppFont.savvo
                          ? sample
                          : sample.inSystemFont(),
                    ),
                    const Spacer(),
                    AnimatedOpacity(
                      opacity: selected ? 1 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(
                        CupertinoIcons.checkmark_circle_fill,
                        color: accent,
                        size: 22,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SavvoSpacing.xs),
                Text('₹1,250 · Swiggy', style: inFont(SavvoText.bodyStrong)),
                Text(
                  font == AppFont.savvo
                      ? 'Savvo · default'
                      : 'Your phone\'s font',
                  style: inFont(SavvoText.caption),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
