import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/core/theme/theme.dart';

void main() {
  test('Savvo font applies to every text style in the theme', () {
    final t = buildSavvoTheme(fontFamily: savvoFontFamily).textTheme;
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

  test('bar titles can morph into each other when a page opens', () {
    for (final font in [null, savvoFontFamily]) {
      final t = buildSavvoTheme(fontFamily: font).textTheme;
      expect(
        t.navLargeTitleTextStyle.inherit,
        t.navActionTextStyle.inherit,
        reason: '$font',
      );
    }
  });
}
