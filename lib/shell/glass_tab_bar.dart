import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../core/theme/theme.dart';

/// One entry in the [GlassTabBar].
class GlassTabItem {
  /// Creates a tab item.
  const GlassTabItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });

  /// Icon when not selected.
  final IconData icon;

  /// Icon when selected.
  final IconData activeIcon;

  /// Text under the icon; also the VoiceOver/TalkBack label.
  final String label;
}

/// Floating, pill-shaped tab bar with a "liquid glass" look: the content
/// scrolling behind it is blurred and saturated, with a light tint, a bright
/// rim and a soft shadow. The selected tab sits on a mint glass pill that
/// slides between tabs.
///
/// With [onCenterTap] set, a round + button sits in the middle (between the
/// first and second half of [items]) for the app's main action, Quick add.
///
/// Drawn entirely in Flutter, so it looks the same on Android and iPhone.
/// Place it in a [Stack] above the content; it does not position itself.
class GlassTabBar extends StatelessWidget {
  /// Creates the bar.
  const GlassTabBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.onCenterTap,
    this.centerLabel = 'Add',
  });

  /// Height of the bar in points. The shell uses this to inset content.
  static const double height = 64;

  /// Called when the centre action (the round + button) is tapped. When
  /// null there is no centre button.
  final VoidCallback? onCenterTap;

  /// VoiceOver/TalkBack label for the centre button.
  final String centerLabel;

  /// Tabs, left to right.
  final List<GlassTabItem> items;

  /// Index of the selected tab.
  final int currentIndex;

  /// Called with the tapped tab's index.
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final brightness = CupertinoTheme.brightnessOf(context);
    const radius = BorderRadius.all(Radius.circular(SavvoRadius.pill));

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: SavvoGlass.shadow(brightness),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.compose(
            outer: ImageFilter.blur(
              sigmaX: SavvoGlass.blurSigma,
              sigmaY: SavvoGlass.blurSigma,
            ),
            inner: ColorFilter.matrix(saturationMatrix(SavvoGlass.saturation)),
          ),
          child: Container(
            height: height,
            padding: const EdgeInsets.all(SavvoSpacing.xxs + 2),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: SavvoGlass.rim(brightness), width: 1),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: SavvoGlass.tint(brightness),
              ),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final hasCenter = onCenterTap != null;
                final half = items.length ~/ 2;
                final slots = items.length + (hasCenter ? 1 : 0);
                final slot = constraints.maxWidth / slots;
                // Tabs after the centre button sit one slot further right.
                int slotOf(int i) => hasCenter && i >= half ? i + 1 : i;
                Widget tab(int i) => Expanded(
                  child: _TabButton(
                    item: items[i],
                    selected: i == currentIndex,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onTap(i);
                    },
                  ),
                );
                return Stack(
                  children: [
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 320),
                      curve: Curves.easeOutBack,
                      left: slot * slotOf(currentIndex),
                      top: 0,
                      bottom: 0,
                      width: slot,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: radius,
                          color: SavvoGlass.selection(brightness),
                          border: Border.all(
                            color: SavvoGlass.rim(brightness),
                            width: 0.5,
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (
                          var i = 0;
                          i < (hasCenter ? half : items.length);
                          i++
                        )
                          tab(i),
                        if (hasCenter) ...[
                          Expanded(
                            child: _CenterButton(
                              label: centerLabel,
                              onTap: onCenterTap!,
                            ),
                          ),
                          for (var i = half; i < items.length; i++) tab(i),
                        ],
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// The round Deep Mint + in the middle of the bar. Springs down when
/// pressed and gives a firm haptic, since it starts the app's main action.
class _CenterButton extends StatefulWidget {
  const _CenterButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  State<_CenterButton> createState() => _CenterButtonState();
}

class _CenterButtonState extends State<_CenterButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final fill = CupertinoDynamicColor.resolve(SavvoColors.deepMint, context);
    final onFill = CupertinoDynamicColor.resolve(SavvoColors.onAccent, context);
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: () {
          HapticFeedback.mediumImpact();
          widget.onTap();
        },
        child: Center(
          child: AnimatedScale(
            scale: _down ? 0.86 : 1,
            duration: Duration(milliseconds: _down ? 90 : 320),
            curve: _down ? Curves.easeOut : Curves.elasticOut,
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: fill,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: fill.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(CupertinoIcons.add, color: onFill, size: 28),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final GlassTabItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = CupertinoDynamicColor.resolve(
      selected ? SavvoColors.deepMint : SavvoColors.inkSecondary,
      context,
    );
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TweenAnimationBuilder<double>(
              key: ValueKey(selected),
              tween: Tween(begin: selected ? 0.7 : 1, end: 1),
              duration: const Duration(milliseconds: 420),
              curve: Curves.elasticOut,
              builder: (context, s, child) =>
                  Transform.scale(scale: s, child: child),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 160),
                child: Icon(
                  selected ? item.activeIcon : item.icon,
                  key: ValueKey(selected),
                  size: 24,
                  color: color,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(item.label, style: SavvoText.tabLabel.copyWith(color: color)),
          ],
        ),
      ),
    );
  }
}
