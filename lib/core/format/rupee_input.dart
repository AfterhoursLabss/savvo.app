import 'dart:math' as math;

import 'package:flutter/services.dart';

import 'currency.dart';

/// Groups a whole-rupee amount the Indian way while it's typed: 125000 shows
/// as 1,25,000. Anything but digits is dropped, and the cursor stays behind
/// the digit it was behind.
class RupeeInputFormatter extends TextInputFormatter {
  /// Creates the formatter.
  const RupeeInputFormatter();

  /// Longest amount it takes: 99,99,99,999.
  static const maxDigits = 9;

  /// [paise] as the field shows it, without the ₹; empty for zero.
  static String textFor(int paise) =>
      paise == 0 ? '' : groupIndian(paise ~/ 100);

  /// What the field holds, in paise; null while it's empty.
  static int? paiseFrom(String text) {
    final rupees = int.tryParse(_digits(text));
    return rupees == null ? null : rupees * 100;
  }

  static String _digits(String s) => s.replaceAll(RegExp('[^0-9]'), '');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final rupees = int.tryParse(_digits(newValue.text));
    if (rupees == null) return TextEditingValue.empty;
    if ('$rupees'.length > maxDigits) return oldValue;
    final text = groupIndian(rupees);

    // Counted from the end, which leading zeros and commas don't move.
    final cursor = newValue.selection.end;
    final after = cursor < 0
        ? 0
        : _digits(newValue.text.substring(cursor)).length;
    var offset = text.length;
    for (var left = math.min(after, '$rupees'.length); left > 0; offset--) {
      if (text[offset - 1] != ',') left--;
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
