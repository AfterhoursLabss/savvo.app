import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/widgets/category_picker.dart';

void main() {
  testWidgets('every category fits on a phone screen; tapping picks it', (
    tester,
  ) async {
    tester.view
      ..physicalSize =
          const Size(1170, 2532) // a 390 x 844 phone
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    CategoryChoice? picked;
    await tester.pumpWidget(
      CupertinoApp(
        home: Builder(
          builder: (context) => CupertinoButton(
            onPressed: () async => picked = await showCategoryPicker(
              context,
              current: Category.food,
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final scrollable = tester.state<ScrollableState>(
      find.byType(Scrollable).last,
    );
    expect(scrollable.position.maxScrollExtent, 0);
    for (final c in Category.all) {
      expect(find.bySemanticsLabel(c.label), findsOneWidget, reason: c.label);
    }
    expect(find.bySemanticsLabel('New category'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Travel'));
    await tester.pumpAndSettle();
    expect(picked?.category, Category.travel);
  });
}
