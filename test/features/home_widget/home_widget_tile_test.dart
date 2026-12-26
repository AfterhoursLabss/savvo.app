import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/features/home_widget/home_widget_source.dart';
import 'package:savvo/features/home_widget/home_widget_tile.dart';

import '../../helpers.dart';

/// A home screen that adds the widget when [accept] is set.
class _FakeHomeScreen implements HomeWidgetSource {
  bool canAdd = true;
  bool accept = true;
  int added = 0;
  int asked = 0;

  @override
  bool get isSupported => true;

  @override
  Future<HomeWidgetState> state() async => (canAdd: canAdd, added: added);

  @override
  Future<bool> add() async {
    asked++;
    return accept;
  }
}

void main() {
  late _FakeHomeScreen phone;

  Future<void> open(WidgetTester tester) async {
    phone = _FakeHomeScreen();
    final stores = await makeStores();
    await tester.pumpWidget(
      wrapApp(
        stores,
        CupertinoPageScaffold(
          child: Center(child: HomeWidgetTile(source: phone)),
        ),
      ),
    );
    await tester.pump();
  }

  void lifecycle(WidgetTester tester, AppLifecycleState state) =>
      tester.binding.handleAppLifecycleStateChanged(state);

  final byHand = find.text('Add it from your home screen');

  testWidgets('asks the phone, then says it was added', (tester) async {
    await open(tester);
    expect(find.text('Add'), findsOneWidget);

    await tester.tap(find.text('Home screen widget'));
    await tester.pump();
    expect(phone.asked, 1);

    // The phone's question covers Savvo for longer than the wait.
    lifecycle(tester, AppLifecycleState.inactive);
    await tester.pump(HomeWidgetTile.patience * 2);
    expect(byHand, findsNothing);

    phone.added = 1;
    lifecycle(tester, AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump();
    expect(find.text('Added'), findsOneWidget);
    expect(find.text('Added to your home screen'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 4));
  });

  testWidgets('says nothing when the user said no', (tester) async {
    await open(tester);
    await tester.tap(find.text('Home screen widget'));
    await tester.pump();
    lifecycle(tester, AppLifecycleState.inactive);
    lifecycle(tester, AppLifecycleState.resumed);
    await tester.pump(HomeWidgetTile.patience * 2);
    expect(find.text('Added to your home screen'), findsNothing);
    expect(byHand, findsNothing);
    expect(find.text('Add'), findsOneWidget);
  });

  testWidgets('explains how when the phone never asks', (tester) async {
    await open(tester);
    await tester.tap(find.text('Home screen widget'));
    await tester.pump();
    expect(byHand, findsNothing);
    await tester.pump(HomeWidgetTile.patience);
    await tester.pumpAndSettle();
    expect(byHand, findsOneWidget);
  });

  testWidgets('explains how when the phone refuses', (tester) async {
    await open(tester);
    phone.accept = false;
    await tester.tap(find.text('Home screen widget'));
    await tester.pumpAndSettle();
    expect(byHand, findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(byHand, findsNothing);
  });
}
