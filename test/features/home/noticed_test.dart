import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/features/home/nudge_picture.dart';
import 'package:savvo/features/home/nudges.dart';
import 'package:savvo/features/home/widgets/nudge_scene.dart';
import 'package:savvo/features/home/widgets/noticed.dart';
import 'package:savvo/features/share/share_screen.dart';

import '../../helpers.dart';

void main() {
  const picture = TankPicture(share: 0.5, label: '50%');
  const nudges = [
    Nudge(
      id: 'a',
      kind: NudgeKind.headsUp,
      title: 'A',
      share: 'A',
      body: 'a',
      priority: 3,
      picture: picture,
    ),
    Nudge(
      id: 'b',
      kind: NudgeKind.win,
      title: 'A much longer statement that runs over several lines',
      share: 'A much longer statement that runs over several lines',
      body: 'b',
      priority: 2,
      picture: picture,
    ),
    Nudge(
      id: 'c',
      kind: NudgeKind.fun,
      title: 'C',
      share: 'C',
      body: 'c',
      priority: 1,
      picture: picture,
    ),
  ];

  Future<void> pump(
    WidgetTester tester,
    List<Nudge> nudges, {
    double above = 0,
    bool still = false,
  }) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      CupertinoApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: still),
          child: child!,
        ),
        home: CupertinoPageScaffold(
          child: ListView(
            children: [
              SizedBox(height: above),
              Noticed(nudges: nudges),
              const SizedBox(height: 900),
            ],
          ),
        ),
      ),
    );
  }

  Rect cardOf(WidgetTester tester, String id) =>
      tester.getRect(find.byKey(ValueKey(id)));

  double builtOf(WidgetTester tester, String id) =>
      (tester
                  .widget<CustomPaint>(
                    find.descendant(
                      of: find.byKey(ValueKey(id)),
                      matching: find.byWidgetPredicate(
                        (w) =>
                            w is CustomPaint && w.painter is NudgeScenePainter,
                      ),
                    ),
                  )
                  .painter!
              as NudgeScenePainter)
          .t;

  testWidgets('a swipe lands on the next card, with the one after peeking', (
    tester,
  ) async {
    await pump(tester, nudges);
    await tester.pumpAndSettle();
    expect(cardOf(tester, 'a').left, 20);
    expect(cardOf(tester, 'b').left, lessThan(390), reason: 'peeks in');

    await tester.fling(find.text('A'), const Offset(-120, 0), 600);
    await tester.pumpAndSettle();
    expect(cardOf(tester, 'b').left, moreOrLessEquals(20, epsilon: 1));

    await tester.drag(find.byKey(const ValueKey('b')), const Offset(-60, 0));
    await tester.pumpAndSettle();
    expect(
      cardOf(tester, 'b').left,
      moreOrLessEquals(20, epsilon: 1),
      reason: 'a short drag springs back',
    );

    await tester.tapAt(cardOf(tester, 'c').centerLeft + const Offset(6, 0));
    await tester.pumpAndSettle();
    expect(cardOf(tester, 'c').right, moreOrLessEquals(370, epsilon: 1));
  });

  testWidgets('cards share one height, whatever they say', (tester) async {
    await pump(tester, nudges);
    await tester.pumpAndSettle();
    expect(cardOf(tester, 'a').height, cardOf(tester, 'b').height);
  });

  testWidgets('a drawing builds itself once it is on screen', (tester) async {
    await pump(tester, nudges, above: 800);
    await tester.pumpAndSettle();
    expect(builtOf(tester, 'a'), 0, reason: 'still below the screen');

    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(builtOf(tester, 'a'), 1);
    expect(builtOf(tester, 'c'), 0, reason: 'two cards along');
  });

  testWidgets('with animations off, drawings are simply there', (tester) async {
    await pump(tester, nudges, above: 800, still: true);
    expect(builtOf(tester, 'a'), 1);
  });

  testWidgets('reads as kind, title and body; none hides the section', (
    tester,
  ) async {
    await pump(tester, nudges.take(1).toList());
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Heads up. A. a'), findsOneWidget);
    expect(find.bySemanticsLabel('Share this'), findsOneWidget);
    expect(cardOf(tester, 'a').width, 350, reason: 'alone, it fills the row');
    await pump(tester, const []);
    expect(find.text('Savvo noticed'), findsNothing);
  });

  testWidgets('a card can be shared, with nothing to switch on', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final stores = await makeStores();
    await tester.pumpWidget(
      wrapApp(
        stores,
        CupertinoPageScaffold(
          child: ListView(children: const [Noticed(nudges: nudges)]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(CupertinoIcons.share).first);
    await tester.pumpAndSettle();
    expect(find.byType(ShareScreen), findsOneWidget);
    expect(find.bySemanticsLabel('A.'), findsOneWidget);
    expect(find.text('Show amounts'), findsNothing);
  });
}
