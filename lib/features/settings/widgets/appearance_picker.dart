import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/theme.dart';
import '../../../data/settings_store.dart';
import '../../../widgets/theme_reveal.dart';

/// Three tappable mini-previews (System, Light, Dark). Picking one switches
/// the theme with a circular reveal that grows from the tapped card.
class AppearancePicker extends StatelessWidget {
  /// Creates the picker.
  const AppearancePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = SettingsScope.of(context);
    return Padding(
      padding: const EdgeInsets.all(SavvoSpacing.md),
      child: Row(
        children: [
          for (final (i, mode) in AppThemeMode.values.indexed) ...[
            if (i > 0) const SizedBox(width: SavvoSpacing.sm),
            Expanded(
              child: _ModeCard(
                mode: mode,
                selected: settings.themeMode == mode,
                onTap: (globalPosition) {
                  if (settings.themeMode == mode) return;
                  HapticFeedback.selectionClick();
                  ThemeReveal.of(context).run(
                    () => settings.setThemeMode(mode),
                    origin: globalPosition,
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ModeCard extends StatefulWidget {
  const _ModeCard({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final AppThemeMode mode;
  final bool selected;
  final ValueChanged<Offset> onTap;

  @override
  State<_ModeCard> createState() => _ModeCardState();
}

class _ModeCardState extends State<_ModeCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final accent = CupertinoDynamicColor.resolve(SavvoColors.deepMint, context);
    final track = CupertinoDynamicColor.resolve(SavvoColors.track, context);

    return Semantics(
      button: true,
      selected: widget.selected,
      label: '${widget.mode.label} appearance',
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (d) {
          setState(() => _pressed = false);
          widget.onTap(d.globalPosition);
        },
        child: AnimatedScale(
          scale: _pressed ? 0.95 : 1,
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                height: 92,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(SavvoRadius.card),
                  border: Border.all(
                    color: widget.selected ? accent : track,
                    width: widget.selected ? 2.5 : 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(SavvoRadius.card - 3),
                  child: _Preview(mode: widget.mode),
                ),
              ),
              const SizedBox(height: SavvoSpacing.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    widget.mode.icon,
                    size: 14,
                    color: widget.selected ? accent : null,
                  ),
                  const SizedBox(width: SavvoSpacing.xxs),
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 200),
                    style: SavvoText.caption
                        .copyWith(
                          fontWeight: widget.selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: widget.selected ? accent : null,
                        )
                        .resolve(context),
                    child: Text(widget.mode.label),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A tiny drawing of the Home screen in light, dark, or split (system).
class _Preview extends StatelessWidget {
  const _Preview({required this.mode});

  final AppThemeMode mode;

  @override
  Widget build(BuildContext context) {
    return switch (mode) {
      AppThemeMode.light => const _MiniScreen(dark: false),
      AppThemeMode.dark => const _MiniScreen(dark: true),
      AppThemeMode.system => const Row(
        children: [
          Expanded(
            child: ClipRect(child: _MiniScreen(dark: false, clipRight: true)),
          ),
          Expanded(
            child: ClipRect(child: _MiniScreen(dark: true, clipLeft: true)),
          ),
        ],
      ),
    };
  }
}

class _MiniScreen extends StatelessWidget {
  const _MiniScreen({
    required this.dark,
    this.clipLeft = false,
    this.clipRight = false,
  });

  final bool dark;
  final bool clipLeft;
  final bool clipRight;

  @override
  Widget build(BuildContext context) {
    final bg = dark ? const Color(0xFF000000) : const Color(0xFFF2F2F7);
    final card = dark ? const Color(0xFF1C1C1E) : const Color(0xFFFFFFFF);
    final line = dark ? const Color(0xFF48484A) : const Color(0xFFD1D1D6);
    Widget bar(double w) => Container(
      width: w,
      height: 4,
      decoration: BoxDecoration(
        color: line,
        borderRadius: BorderRadius.circular(2),
      ),
    );

    return ColoredBox(
      color: bg,
      child: OverflowBox(
        alignment: clipLeft ? Alignment.centerRight : Alignment.centerLeft,
        maxWidth: clipLeft || clipRight ? double.infinity : null,
        child: SizedBox(
          width: clipLeft || clipRight ? 96 : null,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bar(28),
                const SizedBox(height: 6),
                Container(
                  height: 26,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: card,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            bar(20),
                            const SizedBox(height: 3),
                            bar(32),
                          ],
                        ),
                      ),
                      Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: SavvoColors.mint, width: 3),
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Container(
                  height: 12,
                  decoration: BoxDecoration(
                    color: card,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
