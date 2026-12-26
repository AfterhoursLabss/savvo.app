import 'package:flutter/cupertino.dart';

import '../core/format/currency.dart';
import '../core/theme/theme.dart';

/// Shows a rupee amount that counts smoothly to its new value whenever
/// [paise] changes (and up from zero the first time it appears).
class AnimatedRupees extends StatefulWidget {
  /// Creates the counter.
  const AnimatedRupees({
    super.key,
    required this.paise,
    this.style,
    this.prefix = '',
    this.duration = const Duration(milliseconds: 700),
  });

  /// Target amount in paise.
  final int paise;

  /// Text style.
  final TextStyle? style;

  /// Text before the amount, e.g. '+'.
  final String prefix;

  /// How long one count takes.
  final Duration duration;

  @override
  State<AnimatedRupees> createState() => _AnimatedRupeesState();
}

class _AnimatedRupeesState extends State<AnimatedRupees> {
  double _from = 0;

  @override
  void didUpdateWidget(AnimatedRupees old) {
    super.didUpdateWidget(old);
    if (old.paise != widget.paise) _from = old.paise.toDouble();
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(widget.paise),
      tween: Tween(begin: _from, end: widget.paise.toDouble()),
      duration: widget.duration,
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => Text(
        '${widget.prefix}${formatRupees((value / 100).round() * 100)}',
        style: widget.style,
        semanticsLabel: '${widget.prefix}${formatRupees(widget.paise)}',
      ),
    );
  }
}

/// A big amount in the display face with a small raised ₹ in front, counting
/// to its new value like [AnimatedRupees]. Use it wherever an amount is set
/// large (`amountHero`, `title`); it shrinks to fit the width it gets.
///
/// Totals show whole rupees; set [exact] for a single payment.
class RupeeFigure extends StatefulWidget {
  /// Creates the figure.
  const RupeeFigure({
    super.key,
    required this.paise,
    required this.style,
    this.sign = '',
    this.exact = false,
  });

  /// Amount in paise; below zero shows a minus sign.
  final int paise;

  /// Shows the paise too when there are any, and doesn't count up.
  final bool exact;

  /// Put before the ₹, e.g. "+" for money in.
  final String sign;

  /// A display style such as [SavvoText.amountHero], not yet resolved.
  final TextStyle style;

  @override
  State<RupeeFigure> createState() => _RupeeFigureState();
}

class _RupeeFigureState extends State<RupeeFigure> {
  double _from = 0;

  /// ₹ height next to the digits.
  static const _signScale = 0.52;

  /// Capital and digit height of both faces, as a share of the font size.
  static const _capHeight = 0.7;

  @override
  void didUpdateWidget(RupeeFigure old) {
    super.didUpdateWidget(old);
    if (old.paise != widget.paise) _from = old.paise.toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style.resolve(context);
    final size = style.fontSize!;
    final sign = SavvoText.body.copyWith(
      fontSize: size * _signScale,
      height: 1,
      color: style.color,
    );
    return Semantics(
      label: '${widget.sign}${formatRupees(widget.paise)}',
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          key: ValueKey(widget.paise),
          tween: Tween(begin: _from, end: widget.paise.toDouble()),
          duration: widget.exact
              ? Duration.zero
              : const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) {
            final text = formatRupees(
              widget.exact ? widget.paise : (value / 100).round() * 100,
            );
            final digits = text.replaceFirst('₹', '');
            return Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                if (widget.sign.isNotEmpty) Text(widget.sign, style: style),
                if (digits.startsWith('-')) Text('−', style: style),
                Transform.translate(
                  // Lines the top of the ₹ up with the top of the digits.
                  offset: Offset(0, -size * _capHeight * (1 - _signScale)),
                  child: Text('₹', style: sign),
                ),
                SizedBox(width: size * 0.05),
                Text(digits.replaceFirst('-', ''), style: style),
              ],
            );
          },
        ),
      ),
    );
  }
}
