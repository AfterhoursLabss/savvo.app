/// Formats [paise] as Indian rupees with lakh/crore grouping.
///
/// Amounts are stored as integer paise to avoid floating-point errors.
/// Paise are shown only when non-zero, unless [showPaise] forces them.
///
/// ```dart
/// formatRupees(25000)        // '₹250'
/// formatRupees(12500000)     // '₹1,25,000'
/// formatRupees(12345)        // '₹123.45'
/// formatRupees(-80000)       // '-₹800'
/// ```
String formatRupees(int paise, {bool showPaise = false}) {
  final negative = paise < 0;
  final abs = paise.abs();
  final rupees = abs ~/ 100;
  final fraction = abs % 100;

  final buffer = StringBuffer();
  if (negative) buffer.write('-');
  buffer
    ..write('₹')
    ..write(groupIndian(rupees));
  if (showPaise || fraction != 0) {
    buffer
      ..write('.')
      ..write(fraction.toString().padLeft(2, '0'));
  }
  return buffer.toString();
}

/// Groups digits the Indian way: last three, then pairs (12,34,567).
String groupIndian(int value) {
  final digits = value.toString();
  if (digits.length <= 3) return digits;

  final lastThree = digits.substring(digits.length - 3);
  var rest = digits.substring(0, digits.length - 3);
  final pairs = <String>[];
  while (rest.length > 2) {
    pairs.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) pairs.insert(0, rest);
  return '${pairs.join(',')},$lastThree';
}

/// Like [formatRupees] but always shows the sign: "+₹500" for money in,
/// "-₹500" for money out, "₹0" for zero.
String formatSignedRupees(int paise, {bool showPaise = false}) {
  final s = formatRupees(paise, showPaise: showPaise);
  return paise > 0 ? '+$s' : s;
}
