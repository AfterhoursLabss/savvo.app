import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/widgets/amount_sheet.dart';
import 'package:savvo/widgets/savvo_sheet.dart';

void main() {
  /// Shows a page whose button runs [open], and taps it.
  Future<void> open(
    WidgetTester tester,
    Future<void> Function(BuildContext) open, {
    Size size = const Size(390, 844),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      CupertinoApp(
        home: Builder(
          builder: (context) => CupertinoButton(
            onPressed: () => open(context),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  group('askSheet', () {
    for (final (name, close, expected) in [
      ('yes', (WidgetTester t) => t.tap(find.text('Allow')), true),
      ('no', (WidgetTester t) => t.tap(find.text('Not now')), false),
      ('outside', (WidgetTester t) => t.tapAt(const Offset(195, 40)), false),
      (
        'pulling it down',
        (WidgetTester t) =>
            t.drag(find.text('Read bank SMS?'), const Offset(0, 200)),
        false,
      ),
    ]) {
      testWidgets('answers $expected on $name', (tester) async {
        bool? answer;
        await open(tester, (context) async {
          answer = await askSheet(
            context,
            title: 'Read bank SMS?',
            points: const [SheetPoint.step('One'), SheetPoint.step('Two')],
            yes: 'Allow',
          );
        });
        expect(find.text('2'), findsOneWidget, reason: 'steps are numbered');
        await close(tester);
        await tester.pumpAndSettle();
        expect(find.byType(SavvoSheet), findsNothing);
        expect(answer, expected);
      });
    }

    testWidgets('a short pull springs back', (tester) async {
      await open(
        tester,
        (context) => askSheet(context, title: 'Read bank SMS?', yes: 'Allow'),
      );
      final before = tester.getTopLeft(find.text('Read bank SMS?'));
      await tester.timedDrag(
        find.text('Read bank SMS?'),
        const Offset(0, 50),
        const Duration(seconds: 1),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Read bank SMS?')), before);
    });
  });

  testWidgets('a wheel gives its value only on the button', (tester) async {
    int? picked = -1;
    Future<void> show(BuildContext context) async {
      picked = await showWheelSheet<int>(
        context,
        title: 'Day',
        initial: 3,
        wheel: (context, onChanged) => SizedBox(
          height: sheetWheelHeight,
          child: CupertinoButton(
            onPressed: () => onChanged(7),
            child: const Text('Seven'),
          ),
        ),
      );
    }

    await open(tester, show);
    await tester.tap(find.text('Seven'));
    await tester.tapAt(const Offset(195, 40));
    await tester.pumpAndSettle();
    expect(picked, isNull);

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Seven'));
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(picked, 7);
  });

  testWidgets('buttons stay in reach on a small phone with the keyboard up', (
    tester,
  ) async {
    int? paise;
    await open(tester, size: const Size(320, 568), (context) async {
      paise = await showAmountSheet(
        context,
        title: 'Monthly income',
        message: 'Your salary, or what you usually get each month. ' * 3,
        initialPaise: 4500000,
        allowClear: true,
      );
    });
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getBottomLeft(find.text('Remove')).dy, lessThan(568 - 260));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(paise, 4500000);
  });

  testWidgets('keeps to a readable width on a tablet', (tester) async {
    await open(
      tester,
      size: const Size(1200, 1600),
      (context) => askSheet(context, title: 'Read bank SMS?', yes: 'Allow'),
    );
    final button = tester.getRect(find.text('Allow'));
    expect(button.center.dx, closeTo(600, 1));
    final title = tester.getRect(find.text('Read bank SMS?'));
    expect(title.left, greaterThanOrEqualTo(600 - SavvoSheet.maxWidth / 2));
  });
}
