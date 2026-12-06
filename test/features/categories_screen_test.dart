import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/features/categories/categories_screen.dart';

import '../helpers.dart';

void main() {
  tearDown(() => Category.setCustom(const []));

  testWidgets('add a category: description required, files old payments', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1170, 5000)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final stores = await makeStores(
      transactions: [
        Transaction(
          id: 'a',
          amountPaise: 89900,
          payee: 'Supertails',
          category: Category.other,
          date: testNow,
          source: TransactionSource.sms,
          needsReview: true,
        ),
      ],
    );
    await tester.pumpWidget(wrapApp(stores, const CategoriesScreen()));
    expect(find.text('Investment'), findsOneWidget); // new built-ins listed

    await tester.tap(find.text('New category'));
    await tester.pumpAndSettle();

    final fields = find.byType(CupertinoTextField);
    await tester.enterText(fields.at(0), 'Pets');
    await tester.pump();
    // Name alone is not enough: the button stays disabled and says why.
    expect(find.text('Add a name and description'), findsOneWidget);
    await tester.tap(find.text('Add a name and description'));
    await tester.pump();
    expect(Category.custom, isEmpty);

    await tester.enterText(fields.at(1), 'Supertails, vet, dog food');
    await tester.pump();
    await tester.tap(find.text('Add category'));
    await tester.pumpAndSettle();

    expect(Category.custom.single.label, 'Pets');
    expect(stores.store.byId('a')!.category.label, 'Pets');
    expect(find.text('Pets saved · 1 payment moved in'), findsOneWidget);
    expect(find.text('Pets'), findsOneWidget);
  });
}
