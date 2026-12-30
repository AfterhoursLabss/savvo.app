import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/features/reminders/background.dart';
import 'package:savvo/features/reminders/saved_confirmation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

/// `BankSmsReceiver.kt` runs while Savvo is closed, so it repeats a few
/// things Dart decides. These tests fail when the two drift apart.
void main() {
  final kotlin = File(
    'android/app/src/main/kotlin/com/oxvishall/savvo/BankSmsReceiver.kt',
  ).readAsStringSync();

  test('starts the same task with the same wait', () {
    expect(kotlin, contains('TASK = "$confirmSavedTask"'));
    expect(
      kotlin,
      contains('DELAY_MINUTES = ${savedConfirmationDelay.inMinutes}L'),
    );
  });

  test('reads the choices under the names Dart saves them', () async {
    final s = await makeStores();
    await s.settings.setSmsEnabled(true);
    await s.settings.setConfirmSaved(on: false);
    final saved = (await SharedPreferences.getInstance()).getKeys();
    for (final key in ['sms_enabled', 'confirm_saved_payments']) {
      expect(saved, contains(key));
      expect(kotlin, contains('getBoolean("flutter.$key"'));
    }
  });

  test('notices the ways banks write an amount, not other messages', () {
    final pattern = RegExp(
      RegExp(r'"""(.+)"""').firstMatch(kotlin)!.group(1)!,
      caseSensitive: false,
    );
    for (final body in [
      'Rs.250.00 debited from a/c XX1234 to VPA shop@fakebank',
      'INR 90 spent on card XX1234',
      '₹40 sent to Fake Auto',
      'Acct XXX123 Dr. INR 180.00 on 30/12/26 to KUMAR STORE',
      'A/c *1234 Debited for Rs:120.00 on 30-12-2026',
      'Rs..50 debited from A/c XX1234',
      'Dear UPI user A/C X1234 debited by 250.0 on date 25Dec26 trf to SHOP',
    ]) {
      expect(pattern.hasMatch(body), isTrue, reason: body);
    }
    for (final body in [
      'Your parcel arrives today between 2 and 4 pm',
      '482913 is your login code. Do not share it.',
    ]) {
      expect(pattern.hasMatch(body), isFalse, reason: body);
    }
  });
}
