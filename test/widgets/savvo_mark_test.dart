import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/widgets/savvo_mark.dart';

void main() {
  test('the dip-and-rise starts and ends in place, lowest at 30%', () {
    expect(savvoMarkDrop(0), 0);
    expect(savvoMarkDrop(0.3), closeTo(8, 0.001));
    expect(savvoMarkDrop(1), closeTo(0, 0.001));
    // Overshoots: briefly sits above its place on the way up.
    expect(savvoMarkDrop(0.8), lessThan(0));
  });

  testWidgets('tapping the logo plays once and settles (no loop)', (
    tester,
  ) async {
    await tester.pumpWidget(
      const CupertinoApp(home: Center(child: SavvoLogo(size: 64))),
    );
    await tester.tap(find.bySemanticsLabel('Savvo logo'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a static logo has no label for screen readers', (tester) async {
    await tester.pumpWidget(
      const CupertinoApp(
        home: Center(child: SavvoLogo(size: 64, interactive: false)),
      ),
    );
    expect(find.bySemanticsLabel('Savvo logo'), findsNothing);
    expect(find.byType(SavvoMark), findsOneWidget);
  });
}
