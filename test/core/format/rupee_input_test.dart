import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/core/format/rupee_input.dart';

void main() {
  const formatter = RupeeInputFormatter();

  /// Text with the cursor at `|`.
  TextEditingValue at(String s) => TextEditingValue(
    text: s.replaceAll('|', ''),
    selection: TextSelection.collapsed(offset: s.indexOf('|')),
  );
  String type(String from, String to) {
    final v = formatter.formatEditUpdate(at(from), at(to));
    return v.text.replaceRange(v.selection.end, v.selection.end, '|');
  }

  test('groups the Indian way while typing', () {
    expect(type('|', '4|'), '4|');
    expect(type('450|', '4500|'), '4,500|');
    expect(type('12,500|', '12,5000|'), '1,25,000|');
  });

  test('the cursor stays behind its digit', () {
    expect(type('1,2|50', '1,29|50'), '12,9|50');
    expect(type('12,9|50', '12,|50'), '12|50'.replaceFirst('12|', '1,2|'));
  });

  test('drops anything but digits, and leading zeros', () {
    expect(type('|', '₹ 45k|'), '45|');
    expect(type('0|', '05|'), '5|');
    expect(formatter.formatEditUpdate(at('5|'), at('|')).text, '');
  });

  test('stops at the longest amount', () {
    expect(type('99,99,99,999|', '99,99,99,9999|'), '99,99,99,999|');
  });

  test('to and from paise', () {
    expect(RupeeInputFormatter.textFor(12500000), '1,25,000');
    expect(RupeeInputFormatter.textFor(0), '');
    expect(RupeeInputFormatter.paiseFrom('1,25,000'), 12500000);
    expect(RupeeInputFormatter.paiseFrom(''), isNull);
  });
}
