import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/features/reminders/saved_confirmation.dart';

Transaction _pay(
  String id,
  int paise, {
  String payee = 'Swiggy',
  Category category = Category.food,
  Direction direction = Direction.debit,
  bool excluded = false,
}) => Transaction(
  id: id,
  amountPaise: paise,
  payee: payee,
  category: category,
  date: DateTime(2026, 11, 20, 12),
  direction: direction,
  source: TransactionSource.sms,
  excluded: excluded,
);

void main() {
  test('one payment names the payee and category, and opens it', () {
    final c = SavedConfirmation.of([_pay('a', 42000)])!;
    expect(c.title, '₹420 saved');
    expect(c.body, 'Swiggy · Food. Tap to change.');
    expect(c.paymentId, 'a');
  });

  test('several payments become one notification with the total', () {
    final c = SavedConfirmation.of([
      _pay('a', 42000),
      _pay('b', 80000),
      _pay('c', 2000),
    ])!;
    expect(c.title, '3 payments saved');
    expect(c.body, '₹1,240 total. Tap to review.');
    expect(c.paymentId, isNull);
  });

  test('amounts use Indian grouping', () {
    expect(
      SavedConfirmation.of([_pay('a', 12500000)])!.title,
      '₹1,25,000 saved',
    );
    expect(
      SavedConfirmation.of([_pay('a', 10000000), _pay('b', 2345600)])!.body,
      '₹1,23,456 total. Tap to review.',
    );
  });

  test('money received and own transfers are left out', () {
    final c = SavedConfirmation.of([
      _pay('a', 42000),
      _pay('b', 500000, direction: Direction.credit),
      _pay('c', 900000, excluded: true),
    ])!;
    expect(c.title, '₹420 saved');
    expect(c.paymentId, 'a');
    expect(
      SavedConfirmation.of([_pay('b', 500000, direction: Direction.credit)]),
      isNull,
    );
  });

  test('nothing saved means no notification', () {
    expect(SavedConfirmation.of(const []), isNull);
  });

  test('the words never sound like watching', () {
    for (final c in [
      SavedConfirmation.of([_pay('a', 42000)])!,
      SavedConfirmation.of([_pay('a', 42000), _pay('b', 100)])!,
    ]) {
      final text = '${c.title} ${c.body}'.toLowerCase();
      for (final word in ['detected', 'tracked', 'we saw']) {
        expect(text, isNot(contains(word)));
      }
    }
  });
}
