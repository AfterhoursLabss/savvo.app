import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/core/theme/theme.dart';

void main() {
  test('Nazar font applies to every text style in the theme', () {
    final t = buildSavvoTheme(fontFamily: nazarFontFamily).textTheme;
    for (final s in [
      t.textStyle,
      t.actionTextStyle,
      t.navTitleTextStyle,
      t.navLargeTitleTextStyle,
      t.tabLabelTextStyle,
    ]) {
      expect(s.fontFamily, 'Poppins');
    }
  });

  test('system font leaves the Cupertino default', () {
    final t = buildSavvoTheme().textTheme;
    expect(t.textStyle.fontFamily, isNot('Poppins'));
  });
}
