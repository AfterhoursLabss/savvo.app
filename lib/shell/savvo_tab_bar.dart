import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../core/theme/theme.dart';
import '../widgets/ruled_section.dart';

/// One entry in the [SavvoTabBar].
class SavvoTabItem {
  /// Creates a tab item.
  const SavvoTabItem({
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

/// The tab bar: flat, on the page's own background, with a [Rule] on top.
/// The selected tab turns Deep Mint.
///
/// With [onCenterTap] set, a round + button sits in the middle (between the
/// first and second half of [items]) for the app's main action, Quick add.
///
/// Drawn entirely in Flutter, so it looks the same on Android and iPhone.
/// Place it at the bottom of a [Stack]; it covers the home indicator area.
class SavvoTabBar extends StatelessWidget {
  /// Creates the bar.
  const SavvoTabBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.onCenterTap,
    this.centerLabel = 'Add',
    this.rowKey,
  });

  /// Height of the row of tabs, without the home indicator area. The shell
  /// uses this to inset content.
  static const double height = 64;

  /// Tabs, left to right.
  final List<SavvoTabItem> items;

  /// Index of the selected tab.
  final int currentIndex;

  /// Called with the tapped tab's index.
  final ValueChanged<int> onTap;

  /// Called when the centre action (the round + button) is tapped. When
  /// null there is no centre button.
  final VoidCallback? onCenterTap;

  /// VoiceOver/TalkBack label for the centre button.
  final String centerLabel;

  /// Key for the row of tabs itself, to measure where each tab is.
  final Key? rowKey;

  @override
  Widget build(BuildContext context) {
    final half = items.length ~/ 2;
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
    return ColoredBox(
      color: CupertinoDynamicColor.resolve(SavvoColors.background, context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Rule(),
          SizedBox(
            key: rowKey,
            height: height,
            child: Row(
              children: [
                for (var i = 0; i < half; i++) tab(i),
                if (onCenterTap != null)
                  Expanded(
                    child: _CenterButton(
                      label: centerLabel,
                      onTap: onCenterTap!,
                    ),
                  ),
                for (var i = half; i < items.length; i++) tab(i),
              ],
            ),
          ),
          SizedBox(height: MediaQuery.paddingOf(context).bottom),
        ],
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
                color: CupertinoDynamicColor.resolve(
                  SavvoColors.deepMint,
                  context,
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                CupertinoIcons.add,
                color: CupertinoDynamicColor.resolve(
                  SavvoColors.onAccent,
                  context,
                ),
                size: 28,
              ),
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

  final SavvoTabItem item;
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
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 160),
              child: Icon(
                selected ? item.activeIcon : item.icon,
                key: ValueKey(selected),
                size: 24,
                color: color,
              ),
            ),
            const SizedBox(height: 3),
            Text(item.label, style: SavvoText.tabLabel.copyWith(color: color)),
          ],
        ),
      ),
    );
  }
}
