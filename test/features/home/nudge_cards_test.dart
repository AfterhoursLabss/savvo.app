import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/features/home/nudges.dart';
import 'package:savvo/features/home/widgets/nudge_cards.dart';

void main() {
  testWidgets('each kind gets its own tile and badge', (tester) async {
    tester.view
      ..physicalSize = const Size(1170, 2532)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    const nudges = [
      Nudge(
        id: 'a',
        kind: NudgeKind.headsUp,
        title: 'A',
        body: 'a',
        priority: 4,
      ),
      Nudge(id: 'b', kind: NudgeKind.win, title: 'B', body: 'b', priority: 3),
      Nudge(
        id: 'c',
        kind: NudgeKind.tip,
        title: 'C',
        body: 'c',
        priority: 2,
        category: Category.food,
      ),
      Nudge(id: 'd', kind: NudgeKind.fun, title: 'D', body: 'd', priority: 1),
    ];
    await tester.pumpWidget(
      const CupertinoApp(
        home: CupertinoPageScaffold(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: NudgeCards(nudges: nudges),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final (badge, title) in [
      ('HEADS UP', 'A'),
      ('NICE!', 'B'),
      ('TIP', 'C'),
      ('FUN FACT', 'D'),
    ]) {
      expect(find.text(badge), findsOneWidget, reason: badge);
      expect(find.text(title), findsOneWidget);
      await tester.drag(find.byType(PageView), const Offset(-360, 0));
      await tester.pumpAndSettle();
    }
    expect(find.text('4 of 4'), findsOneWidget);
  });
}
