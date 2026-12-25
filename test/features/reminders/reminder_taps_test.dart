import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/features/reminders/reminder_taps.dart';

class _Shell {
  final opened = <ReminderTap>[];
  void open(ReminderTap tap) => opened.add(tap);
}

void main() {
  setUp(ReminderTaps.reset);

  test('every kind survives the trip through a notification', () {
    expect(
      ReminderTap.parse(const OpenPayment('sms-1f').payload),
      isA<OpenPayment>().having((t) => t.id, 'id', 'sms-1f'),
    );
    expect(
      ReminderTap.parse(const OpenPaymentList().payload),
      isA<OpenPaymentList>(),
    );
    expect(
      ReminderTap.parse(const AddSmallPayments().payload),
      isA<AddSmallPayments>(),
    );
    expect(ReminderTap.parse('from-the-future'), isA<OpenPaymentList>());
  });

  test('the tap that opened Savvo waits for the shell', () {
    ReminderTaps.deliver('payment:a');
    final shell = _Shell();
    ReminderTaps.listen(shell.open);
    expect(shell.opened.single, isA<OpenPayment>());

    ReminderTaps.stop(shell.open);
    ReminderTaps.deliver('small');
    expect(shell.opened, hasLength(1));
    final next = _Shell();
    ReminderTaps.listen(next.open);
    expect(next.opened.single, isA<AddSmallPayments>());
  });
}
