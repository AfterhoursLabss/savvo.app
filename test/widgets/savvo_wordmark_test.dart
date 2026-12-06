import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/widgets/savvo_wordmark.dart';

void main() {
  testWidgets('the name always comes with what the app does', (tester) async {
    await tester.pumpWidget(
      const CupertinoApp(home: Center(child: SavvoWordmark())),
    );
    expect(find.text('savvo'), findsOneWidget);
    expect(find.text('UPI expense\ntracker'), findsOneWidget);
    // Screen readers hear it as one phrase.
    expect(find.bySemanticsLabel('savvo, UPI expense tracker'), findsOneWidget);
  });
}
