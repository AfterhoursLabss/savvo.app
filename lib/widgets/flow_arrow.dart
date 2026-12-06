import 'package:flutter/cupertino.dart';

import '../core/theme/theme.dart';
import '../data/models/transaction.dart';

/// Direction arrow read from the bank SMS: red ↗ for money out, green ↙ for
/// money in. The app decides the direction itself; users never set it.
class FlowArrow extends StatelessWidget {
  /// Creates an arrow for [direction], [size] points tall.
  const FlowArrow({super.key, required this.direction, this.size = 14});

  /// Which way the money went.
  final Direction direction;

  /// Icon size.
  final double size;

  @override
  Widget build(BuildContext context) {
    final out = direction == Direction.debit;
    return Semantics(
      label: out ? 'Money out' : 'Money in',
      child: Icon(
        out ? CupertinoIcons.arrow_up_right : CupertinoIcons.arrow_down_left,
        size: size,
        color: CupertinoDynamicColor.resolve(
          out ? SavvoColors.moneyOut : SavvoColors.moneyIn,
          context,
        ),
      ),
    );
  }
}
