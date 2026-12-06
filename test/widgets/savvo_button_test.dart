import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/widgets/dots_loader.dart';
import 'package:savvo/widgets/savvo_button.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget button, Brightness b) =>
      tester.pumpWidget(
        CupertinoApp(
          theme: CupertinoThemeData(brightness: b),
          home: Center(child: button),
        ),
      );

  double contrast(Color a, Color b) {
    final la = a.computeLuminance() + 0.05;
    final lb = b.computeLuminance() + 0.05;
    return la > lb ? la / lb : lb / la;
  }

  Color fillOf(WidgetTester tester) =>
      (tester
                  .widget<AnimatedContainer>(find.byType(AnimatedContainer))
                  .decoration!
              as BoxDecoration)
          .color!;

  for (final b in Brightness.values) {
    testWidgets('disabled label stays readable ($b)', (tester) async {
      await pump(tester, const SavvoButton(label: 'Save', onPressed: null), b);
      final text = tester.widget<Text>(find.text('Save'));
      expect(contrast(text.style!.color!, fillOf(tester)), greaterThan(3.0));
    });

    testWidgets('enabled label contrasts with the fill ($b)', (tester) async {
      await pump(tester, SavvoButton(label: 'Save', onPressed: () {}), b);
      final text = tester.widget<Text>(find.text('Save'));
      expect(contrast(text.style!.color!, fillOf(tester)), greaterThan(4.0));
    });
  }

  testWidgets('loading shows dots and ignores taps', (tester) async {
    var taps = 0;
    await pump(
      tester,
      SavvoButton(label: 'Export', loading: true, onPressed: () => taps++),
      Brightness.light,
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(DotsLoader), findsOneWidget);
    await tester.tap(find.byType(SavvoButton));
    expect(taps, 0);
  });
}
