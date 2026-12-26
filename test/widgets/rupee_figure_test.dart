import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/core/theme/theme.dart';
import 'package:savvo/widgets/animated_rupees.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    CupertinoApp(
      home: Center(child: SizedBox(width: 300, child: child)),
    ),
  );

  testWidgets('a single payment keeps its paise from the first frame', (
    tester,
  ) async {
    await pump(
      tester,
      const RupeeFigure(
        paise: 18950,
        exact: true,
        sign: '+',
        style: SavvoText.amountHero,
      ),
    );
    expect(find.text('189.50'), findsOneWidget);
    expect(find.text('+'), findsOneWidget);
    expect(find.bySemanticsLabel('+₹189.50'), findsOneWidget);
  });

  testWidgets('a total counts up to whole rupees', (tester) async {
    await pump(
      tester,
      const RupeeFigure(paise: 12500000, style: SavvoText.amountHero),
    );
    expect(find.text('0'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('1,25,000'), findsOneWidget);
  });

  testWidgets('shrinks to fit large text instead of overflowing', (
    tester,
  ) async {
    await pump(
      tester,
      const MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(3)),
        child: RupeeFigure(paise: 1234567800, style: SavvoText.amountHero),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(RupeeFigure)).width, 300);
  });
}
