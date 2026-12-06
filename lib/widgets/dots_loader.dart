import 'package:flutter/cupertino.dart';

/// Three dots that rise and brighten one after another: Savvo's loading
/// indicator for buttons and inline waits.
class DotsLoader extends StatefulWidget {
  /// Creates a loader in [color]; each dot is [size] points.
  const DotsLoader({super.key, required this.color, this.size = 7});

  /// Dot colour.
  final Color color;

  /// Dot diameter.
  final double size;

  @override
  State<DotsLoader> createState() => _DotsLoaderState();
}

class _DotsLoaderState extends State<DotsLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// 0..1 bump for dot [i]: each dot peaks a third of a cycle after the last.
  double _bump(int i) {
    final t = (_c.value - i * 0.18) % 1.0;
    if (t > 0.5) return 0;
    final x = t / 0.5; // 0..1 over the first half of its cycle
    return x < 0.5 ? x * 2 : (1 - x) * 2;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) SizedBox(width: widget.size * 0.7),
              Transform.translate(
                offset: Offset(0, -widget.size * 0.6 * _bump(i)),
                child: Opacity(
                  opacity: 0.45 + 0.55 * _bump(i),
                  child: Container(
                    width: widget.size,
                    height: widget.size,
                    decoration: BoxDecoration(
                      color: widget.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
