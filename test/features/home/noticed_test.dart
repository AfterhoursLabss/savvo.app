import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/features/home/nudges.dart';
import 'package:savvo/features/home/widgets/noticed.dart';

void main() {
  const nudges = [
    Nudge(id: 'a', kind: NudgeKind.headsUp, title: 'A', body: 'a', priority: 3),
    Nudge(
      id: 'b',
      kind: NudgeKind.win,
      title: 'A much longer statement that runs over several lines',
      body: 'b',
      priority: 2,
    ),
    Nudge(id: 'c', kind: NudgeKind.fun, title: 'C', body: 'c', priority: 1),
  ];

  Future<void> pump(WidgetTester tester, List<Nudge> nudges) =>
      tester.pumpWidget(
        CupertinoApp(
          home: CupertinoPageScaffold(
            child: Center(child: Noticed(nudges: nudges)),
          ),
        ),
      );

  double opacityOf(WidgetTester tester, String title) => tester
      .widget<AnimatedOpacity>(
        find.ancestor(
          of: find.text(title),
          matching: find.byType(AnimatedOpacity),
        ),
      )
      .opacity;

  testWidgets('one statement at a time; Next and swipes go round', (
    tester,
  ) async {
    await pump(tester, nudges);
    expect(find.text('Savvo noticed, 1 of 3'), findsOneWidget);
    expect(opacityOf(tester, 'A'), 1);
    expect(opacityOf(tester, 'C'), 0);
    final height = tester.getSize(find.byType(Noticed)).height;

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Savvo noticed, 2 of 3'), findsOneWidget);
    expect(opacityOf(tester, 'A'), 0);

    await tester.fling(find.byType(Noticed), const Offset(-300, 0), 900);
    await tester.pumpAndSettle();
    expect(opacityOf(tester, 'C'), 1);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(opacityOf(tester, 'A'), 1, reason: 'back to the first');

    await tester.fling(find.byType(Noticed), const Offset(300, 0), 900);
    await tester.pumpAndSettle();
    expect(opacityOf(tester, 'C'), 1, reason: 'and backwards');
    expect(
      tester.getSize(find.byType(Noticed)).height,
      height,
      reason: 'the list below must not jump',
    );
  });

  testWidgets('screen readers only meet the statement on show', (tester) async {
    await pump(tester, nudges);
    expect(find.bySemanticsLabel('Heads up. A. a'), findsOneWidget);
    expect(find.bySemanticsLabel('Fun fact. C. c'), findsNothing);
  });

  testWidgets('a single statement has no Next; none hides the section', (
    tester,
  ) async {
    await pump(tester, nudges.take(1).toList());
    expect(find.text('Savvo noticed'), findsOneWidget);
    expect(find.text('Next'), findsNothing);
    await pump(tester, const []);
    expect(find.text('Savvo noticed'), findsNothing);
  });
}
