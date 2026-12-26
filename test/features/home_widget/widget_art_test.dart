import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/core/theme/theme.dart';
import 'package:savvo/data/models/category.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

/// The widget is drawn in Kotlin, because it has to work while Savvo is
/// closed, so it repeats a few things Dart decides. These tests fail when the
/// two drift apart.
void main() {
  String kotlin(String name) => File(
    'android/app/src/main/kotlin/com/oxvishall/savvo/$name.kt',
  ).readAsStringSync();

  String hex(Color c) =>
      '0x${c.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()}';

  test('wears the same colours as Home, day and night', () {
    final art = kotlin('WidgetArt');
    final palettes = RegExp(
      r'(DAY|NIGHT)\((.+?)\n        \)',
      dotAll: true,
    ).allMatches(art).map((m) => m.group(2)!).toList();
    expect(palettes, hasLength(2));
    const colours = <String, CupertinoDynamicColor>{
      'sky': SavvoColors.sky,
      'onSky': SavvoColors.onSky,
      'onSkySecondary': SavvoColors.onSkySecondary,
      'building': SavvoColors.building,
      'buildingLit': SavvoColors.buildingLit,
      'windowLit': SavvoColors.windowLit,
      'sunMoon': SavvoColors.sunMoon,
      'street': SavvoColors.street,
    };
    for (final MapEntry(key: name, value: color) in colours.entries) {
      expect(palettes[0], contains('            $name = ${hex(color.color)}'));
      expect(
        palettes[1],
        contains('            $name = ${hex(color.darkColor)}'),
      );
    }
    expect(art, contains('ON_STREET = ${hex(SavvoColors.onStreet)}'));
  });

  test('uses fonts that are in the app', () {
    final names = RegExp(
      r'asset\("(.+?)"',
    ).allMatches(kotlin('WidgetArt')).map((m) => m.group(1)!);
    expect(names, hasLength(2));
    for (final name in names) {
      expect(File('assets/fonts/$name').existsSync(), isTrue, reason: name);
    }
  });

  test('reads the snapshot under the name Dart saves it', () async {
    final s = await makeStores();
    await s.settings.saveWidgetSnapshot('{}');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('widget_snapshot'), '{}');
    expect(
      kotlin('WidgetSnapshot'),
      contains('KEY = "flutter.widget_snapshot"'),
    );
  });

  test('its buttons open categories that exist', () {
    final ids = RegExp(
      r'R\.id\.widget_\w+ to "(\w+)"',
    ).allMatches(kotlin('QuickAddWidget')).map((m) => m.group(1)!).toList();
    expect(ids, ['food', 'travel', 'groceries']);
    expect([for (final id in ids) Category.byId(id).id], ids);
  });
}
