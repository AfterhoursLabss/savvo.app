import 'package:flutter/painting.dart' show Color;
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/features/sms/sms_importer.dart';

import '../helpers.dart';

Transaction sms(String id, String payee, {Category? c, bool review = true}) =>
    Transaction(
      id: id,
      amountPaise: 10000,
      payee: payee,
      category: c ?? Category.other,
      date: testNow,
      source: TransactionSource.sms,
      needsReview: review,
    );

void main() {
  tearDown(() => Category.setCustom(const []));

  test('fixing one payment teaches all payments to that payee', () async {
    final stores = await makeStores(
      transactions: [
        sms('a', 'Om Sai Traders'),
        sms('b', 'OM SAI TRADERS'),
        sms('c', 'Om Sai Traders', c: Category.food, review: false),
        sms('d', 'Someone Else'),
      ],
    );
    final moved = await stores.store.setCategory('a', Category.groceries);

    expect(moved, 1); // b; c was confirmed as Food, d is another payee
    expect(stores.store.byId('b')!.category, Category.groceries);
    expect(stores.store.byId('c')!.category, Category.food);

    // New SMS from that payee use the learned rule.
    await SmsImporter(stores.store).import([
      SmsMessage(
        sender: 'VM-SBIUPI',
        body:
            'Dear UPI user A/C X7302 debited by 80.00 on date 20Nov26 trf to '
            'OM SAI TRADERS Refno 244640099999.',
        received: testNow,
      ),
    ]);
    final imported = stores.store.transactions.firstWhere(
      (t) => t.reference == '244640099999',
    );
    expect(imported.category, Category.groceries);
    expect(imported.needsReview, isFalse);
  });

  test('re-check moves old SMS payments out of Other', () async {
    final stores = await makeStores(
      transactions: [
        sms('a', 'Zerodha Broking'),
        sms('b', 'Meena R K'),
        sms('c', 'Mystery Co Plc'),
        sms('d', 'Swiggy', review: false), // confirmed Other by the user
      ],
    );
    final changed = await stores.store.recategorize();
    expect(changed, 2);
    expect(stores.store.byId('a')!.category, Category.investment);
    expect(stores.store.byId('b')!.category, Category.transfer);
    expect(stores.store.byId('c')!.category, Category.other);
    expect(stores.store.byId('d')!.category, Category.other);
  });

  test(
    're-check moves restaurants taken for people out of Transfers',
    () async {
      final stores = await makeStores(
        transactions: [
          sms('a', 'Taco Bell', c: Category.transfer, review: false),
          sms('b', 'Meena R K', c: Category.transfer, review: false),
          // An own-account transfer stays where it is.
          sms(
            'c',
            'Burger Point',
            c: Category.transfer,
            review: false,
          ).copyWith(excluded: true),
        ],
      );
      final changed = await stores.store.recategorize();
      expect(changed, 1);
      expect(stores.store.byId('a')!.category, Category.food);
      expect(stores.store.byId('b')!.category, Category.transfer);
      expect(stores.store.byId('c')!.category, Category.transfer);
    },
  );

  test('a Transfer the user chose for a restaurant stays', () async {
    final stores = await makeStores(
      transactions: [sms('a', 'Taco Bell', c: Category.food, review: false)],
    );
    await stores.store.setCategory('a', Category.transfer);
    await stores.store.recategorize();
    expect(stores.store.byId('a')!.category, Category.transfer);
  });

  test('custom categories are saved and used for matching', () async {
    final stores = await makeStores(transactions: [sms('a', 'Supertails')]);
    final pets = await stores.categories.add(
      label: 'Pets',
      description: 'Supertails, vet, dog food',
      iconKey: 'paw',
      color: const Color(0xFFFFD6BA),
    );
    expect(Category.all, contains(pets));
    expect(Category.byId(pets.id).label, 'Pets');

    await stores.store.recategorize();
    expect(stores.store.byId('a')!.category, pets);

    await stores.categories.update(pets.copyWith(label: 'Pet care'));
    expect(stores.store.byId('a')!.category.label, 'Pet care');

    await stores.categories.delete(pets.id);
    expect(stores.store.byId('a')!.category, Category.other);
  });
}
