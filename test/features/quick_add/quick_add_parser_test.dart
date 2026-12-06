import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/features/quick_add/quick_add_parser.dart';

void main() {
  test('amount first, then payee', () {
    final d = parseQuickAdd('200 petrol');
    expect(d.amountPaise, 20000);
    expect(d.payee, 'Petrol');
    expect(d.category, Category.fuel);
  });

  test('Hinglish phrase with filler words', () {
    final d = parseQuickAdd('doodh wale ko 600 diye');
    expect(d.amountPaise, 60000);
    expect(d.payee, 'Doodh');
    expect(d.category, Category.groceries);
  });

  test('currency prefixes, commas, decimals and k', () {
    expect(parseQuickAdd('₹1,250 swiggy').amountPaise, 125000);
    expect(parseQuickAdd('rs 99.50 chai').amountPaise, 9950);
    expect(parseQuickAdd('rent 12k').amountPaise, 1200000);
  });

  test('unknown words fall back to Other; no number is invalid', () {
    final d = parseQuickAdd('350 gift for priya');
    expect(d.category, Category.gifts);
    expect(d.payee, 'Gift Priya');
    expect(parseQuickAdd('350 random thing').category, Category.other);
    expect(parseQuickAdd('petrol').isValid, isFalse);
    expect(parseQuickAdd('').payee, 'Expense');
  });

  test('short small-spend phrases, either order', () {
    for (final (input, paise, payee, category) in [
      ('40 chai', 4000, 'Chai', Category.food),
      ('auto 60', 6000, 'Auto', Category.travel),
      ('35 samosa', 3500, 'Samosa', Category.food),
      ('vada pav 25', 2500, 'Vada Pav', Category.food),
      ('momos 80', 8000, 'Momos', Category.food),
    ]) {
      final d = parseQuickAdd(input);
      expect(d.amountPaise, paise, reason: input);
      expect(d.payee, payee, reason: input);
      expect(d.category, category, reason: input);
    }
  });
}
