import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/features/export/excel_export.dart';
import 'package:savvo/features/export/export_report.dart';

void main() {
  final now = DateTime(2026, 11, 29, 14, 30);
  final report = ExportReport.build(
    all: [
      Transaction(
        id: 'a',
        amountPaise: 25000,
        payee: 'Swiggy',
        category: Category.food,
        date: DateTime(2026, 11, 29, 13, 10),
        source: TransactionSource.sms,
      ),
      Transaction(
        id: 'b',
        amountPaise: 18900,
        payee: 'Uber',
        category: Category.travel,
        date: DateTime(2026, 11, 27, 19, 42),
        note: 'Airport',
      ),
      Transaction(
        id: 'c',
        amountPaise: 50000,
        payee: 'Refund · Myntra',
        category: Category.shopping,
        date: DateTime(2026, 11, 26),
        direction: Direction.credit,
      ),
    ],
    range: ExportRange.week,
    now: now,
  );

  test('workbook has organised sheets in order', () {
    final book = Excel.decodeBytes(buildExcelReport(report));
    expect(book.tables.keys.toList(), ['Summary', 'Transactions', 'By day']);
    expect(book.getDefaultSheet(), 'Summary');
  });

  test(
    'transactions sheet has a header, one row per payment and a net row',
    () {
      final sheet = Excel.decodeBytes(buildExcelReport(report))['Transactions'];
      final rows = sheet.rows;
      String text(int r, int c) => rows[r][c]?.value.toString() ?? '';
      // Whole amounts come back as ints after a save/load round trip.
      num amount(int r, int c) => switch (rows[r][c]!.value) {
        final IntCellValue v => v.value,
        final DoubleCellValue v => v.value,
        final other => throw StateError('not a number: $other'),
      };

      expect(text(0, 0), 'Date');
      expect(text(0, 5), 'Amount');
      expect(rows.length, 1 + 3 + 1);
      expect(text(1, 2), 'Refund · Myntra'); // oldest first
      expect(text(2, 2), 'Uber');
      expect(text(2, 7), 'Airport');
      expect(text(3, 4), 'Paid');
      expect(amount(3, 5), -250);
      expect(text(4, 0), 'Net (counted)');
      expect(amount(4, 5), closeTo(500 - 439, 0.001));
    },
  );

  test('summary lists totals and categories', () {
    final sheet = Excel.decodeBytes(buildExcelReport(report))['Summary'];
    final cells = sheet.rows
        .expand((r) => r)
        .map((c) => c?.value.toString())
        .toList();
    expect(cells, contains('Nazar expense report'));
    expect(cells, contains('Spending by category'));
    expect(cells, containsAll(['Food', 'Travel']));
  });

  test('long ranges get a By month sheet', () {
    final yearly = ExportReport.build(
      all: const [],
      range: ExportRange.year,
      now: now,
    );
    final book = Excel.decodeBytes(buildExcelReport(yearly));
    expect(book.tables.keys, contains('By month'));
  });
}
