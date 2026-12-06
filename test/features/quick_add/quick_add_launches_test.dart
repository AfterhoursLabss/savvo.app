import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/features/quick_add/quick_add_launches.dart';

class _Shell {
  final opened = <Category?>[];
  void open(Category? c) => opened.add(c);
}

void main() {
  setUp(QuickAddLaunches.reset);

  test('a tap before anyone listens waits for the listener', () {
    QuickAddLaunches.deliver(Category.food);
    final shell = _Shell();
    QuickAddLaunches.listen(shell.open);
    expect(shell.opened, [Category.food]);
  });

  test('after stop (with a fresh tear-off), taps wait again', () {
    final shell = _Shell();
    QuickAddLaunches.listen(shell.open);
    QuickAddLaunches.stop(shell.open); // a new closure, equal not identical
    QuickAddLaunches.deliver(Category.travel);
    expect(shell.opened, isEmpty);

    final next = _Shell();
    QuickAddLaunches.listen(next.open);
    expect(next.opened, [Category.travel]);
  });
}
