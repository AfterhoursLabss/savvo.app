import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/features/app_update/app_update_source.dart';
import 'package:savvo/features/app_update/update_gate.dart';

class FakeUpdates implements AppUpdateSource {
  FakeUpdates({this.available = true, this.outcome = AppUpdateOutcome.failed});

  bool available;
  AppUpdateOutcome outcome;
  int opened = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<AppUpdateOutcome> update() async {
    opened++;
    return outcome;
  }
}

void main() {
  const blocked = 'Update Savvo to continue';

  Future<void> pump(WidgetTester tester, AppUpdateSource? source) async {
    await tester.pumpWidget(
      CupertinoApp(
        home: UpdateGate(source: source, child: const Text('App')),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> resume(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  }

  testWidgets('no update: the app opens as usual', (tester) async {
    final updates = FakeUpdates(available: false);
    await pump(tester, updates);
    expect(updates.opened, 0);
    expect(find.text(blocked), findsNothing);
    expect(find.text('App'), findsOneWidget);
  });

  testWidgets('opens the update window at launch and when coming back', (
    tester,
  ) async {
    final updates = FakeUpdates(available: false);
    await pump(tester, updates);
    updates.available = true;
    await resume(tester);
    expect(updates.opened, 1);
  });

  testWidgets('closing the window keeps the app behind the update screen', (
    tester,
  ) async {
    final updates = FakeUpdates(outcome: AppUpdateOutcome.canceled);
    await pump(tester, updates);
    expect(updates.opened, 1);
    expect(find.text(blocked), findsOneWidget);

    // Coming back doesn't open the window by itself again, nor let them in.
    await resume(tester);
    expect(updates.opened, 1);
    expect(find.text(blocked), findsOneWidget);

    await tester.tap(find.text('Update now'));
    await tester.pumpAndSettle();
    expect(updates.opened, 2);
    expect(find.text(blocked), findsOneWidget);

    // Updated from the Play Store itself.
    updates.available = false;
    await resume(tester);
    expect(find.text(blocked), findsNothing);
  });

  testWidgets('when Play cannot update, nobody is locked out', (tester) async {
    final updates = FakeUpdates();
    await pump(tester, updates);
    expect(updates.opened, 1);
    expect(find.text(blocked), findsNothing);
  });
}
