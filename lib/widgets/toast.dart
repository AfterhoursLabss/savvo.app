import 'dart:async';
import 'dart:ui';

import 'package:flutter/cupertino.dart';

import '../core/theme/theme.dart';
import '../shell/glass_tab_bar.dart';

OverlayEntry? _current;

/// Shows a short glass message floating just above the tab bar, with an
/// optional action (usually "Undo"). Replaces any toast already showing and
/// hides itself after [duration].
void showToast(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
  IconData icon = CupertinoIcons.checkmark_circle_fill,
  Duration duration = const Duration(milliseconds: 3500),
}) {
  _current?.remove();
  final overlay = Navigator.of(context, rootNavigator: true).overlay!;
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Toast(
      message: message,
      icon: icon,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: duration,
      onDone: () {
        if (_current == entry) _current = null;
        if (entry.mounted) entry.remove();
      },
    ),
  );
  _current = entry;
  overlay.insert(entry);
}

class _Toast extends StatefulWidget {
  const _Toast({
    required this.message,
    required this.icon,
    required this.duration,
    required this.onDone,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Duration duration;
  final VoidCallback onDone;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
      reverseDuration: const Duration(milliseconds: 220),
    )..forward();
    _timer = Timer(widget.duration, _hide);
  }

  Future<void> _hide() async {
    _timer?.cancel();
    if (!mounted) return;
    await _c.reverse();
    widget.onDone();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final brightness = CupertinoTheme.brightnessOf(context);
    final barBottom = media.padding.bottom > 0
        ? media.padding.bottom
        : SavvoSpacing.md;
    final accent = CupertinoDynamicColor.resolve(SavvoColors.deepMint, context);
    final curve = CurvedAnimation(
      parent: _c,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeIn,
    );

    return Positioned(
      left: SavvoSpacing.lg,
      right: SavvoSpacing.lg,
      bottom: barBottom + GlassTabBar.height + SavvoSpacing.sm,
      child: FadeTransition(
        opacity: _c,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.6),
            end: Offset.zero,
          ).animate(curve),
          child: Dismissible(
            key: const ValueKey('toast'),
            direction: DismissDirection.down,
            onDismissed: (_) => widget.onDone(),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(SavvoRadius.card),
                boxShadow: SavvoGlass.shadow(brightness),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(SavvoRadius.card),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: SavvoSpacing.md,
                      vertical: SavvoSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(SavvoRadius.card),
                      border: Border.all(color: SavvoGlass.rim(brightness)),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: SavvoGlass.tint(brightness),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(widget.icon, color: accent, size: 22),
                        const SizedBox(width: SavvoSpacing.sm),
                        Expanded(
                          child: Text(
                            widget.message,
                            style: SavvoText.secondary
                                .copyWith(
                                  color: SavvoColors.ink,
                                  fontWeight: FontWeight.w600,
                                )
                                .resolve(context),
                          ),
                        ),
                        if (widget.actionLabel != null)
                          CupertinoButton(
                            padding: const EdgeInsets.symmetric(
                              horizontal: SavvoSpacing.sm,
                            ),
                            minimumSize: const Size.square(
                              SavvoSpacing.minTapTarget,
                            ),
                            onPressed: () {
                              widget.onAction?.call();
                              _hide();
                            },
                            child: Text(
                              widget.actionLabel!,
                              style: TextStyle(
                                color: accent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
