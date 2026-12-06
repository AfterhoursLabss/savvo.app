import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:savvo/data/models/category.dart';
import 'package:savvo/data/models/transaction.dart';
import 'package:savvo/features/export/export_report.dart';
import 'package:savvo/features/export/pdf_export.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  final now = DateTime(2026, 11, 29, 14, 30);
  final regular = pw.Font.ttf(
    File(
      'assets/fonts/NotoSans-Regular.ttf',
    ).readAsBytesSync().buffer.asByteData(),
  );
  final bold = pw.Font.ttf(
    File(
      'assets/fonts/NotoSans-Bold.ttf',
    ).readAsBytesSync().buffer.asByteData(),
  );

  List<Transaction> sample(int n) => [
    for (var i = 0; i < n; i++)
      Transaction(
        id: '$i',
        amountPaise: 5000 + (i * 3779) % 200000,
        payee: ['Swiggy', 'Uber', 'Airtel', 'Big Bazaar', 'Indian Oil'][i % 5],
        category: Category.all[i % Category.all.length],
        date: now.subtract(Duration(hours: 7 * i + 1)),
        direction: i % 11 == 0 ? Direction.credit : Direction.debit,
        note: i % 4 == 0 ? 'Note $i' : null,
      ),
  ];

  test('builds a multi-page PDF for a month of payments', () async {
    final report = ExportReport.build(
      all: sample(90),
      range: ExportRange.month,
      now: now,
    );
    final bytes = await buildPdfReport(report, regular: regular, bold: bold);
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(10000));

    final out = Platform.environment['NAZAR_PDF_OUT'];
    if (out != null) File(out).writeAsBytesSync(bytes);
  });

  test('builds an empty-period PDF', () async {
    final report = ExportReport.build(
      all: const [],
      range: ExportRange.day,
      now: now,
    );
    final bytes = await buildPdfReport(report, regular: regular, bold: bold);
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });
}
