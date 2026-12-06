import 'package:excel/excel.dart';

import '../../core/format/date.dart';
import 'export_report.dart';

/// Builds an .xlsx workbook for [report] and returns its bytes.
///
/// Sheets, in order:
/// 1. **Summary**: title, period, totals, then spending by category.
/// 2. **Transactions**: one row per payment, oldest first, with a totals row.
/// 3. **By day** (or **By month** for 6-month and 1-year exports).
///
/// Amounts are real numbers (not text) formatted as rupees with Indian
/// grouping, and dates are real dates, so the sheet can be sorted, filtered
/// and summed.
List<int> buildExcelReport(ExportReport report) {
  final excel = Excel.createExcel();
  final defaultName = excel.getDefaultSheet() ?? 'Sheet1';

  _summarySheet(excel['Summary'], report);
  _transactionsSheet(excel['Transactions'], report);
  _periodSheet(excel[report.groupsByMonth ? 'By month' : 'By day'], report);

  excel
    ..setDefaultSheet('Summary')
    ..delete(defaultName);
  return excel.encode()!;
}

// ---- Styles ----------------------------------------------------------------

final _forest = ExcelColor.fromHexString('#0F3D2E');
final _mint = ExcelColor.fromHexString('#A8E6CF');
final _mintSoft = ExcelColor.fromHexString('#E8F7F0');
final _grey = ExcelColor.fromHexString('#6C6C70');
final _line = ExcelColor.fromHexString('#C7C7CC');

/// Rupees with Indian grouping (₹1,25,000.00).
final _rupees = NumFormat.custom(
  formatCode:
      r'[>=10000000]"₹"##\,##\,##\,##0.00;[>=100000]"₹"##\,##\,##0.00;"₹"#,##0.00',
);
final _date = NumFormat.custom(formatCode: 'dd mmm yyyy');
final _month = NumFormat.custom(formatCode: 'mmm yyyy');
final _percent = NumFormat.custom(formatCode: '0.0%');

CellStyle _title() =>
    CellStyle(bold: true, fontSize: 18, fontColorHex: _forest);
CellStyle _muted() => CellStyle(fontColorHex: _grey, fontSize: 10);
CellStyle _label() => CellStyle(fontColorHex: _grey);
CellStyle _section() =>
    CellStyle(bold: true, fontSize: 12, fontColorHex: _forest);
CellStyle _header({HorizontalAlign align = HorizontalAlign.Left}) => CellStyle(
  bold: true,
  fontColorHex: _forest,
  backgroundColorHex: _mint,
  horizontalAlign: align,
  bottomBorder: Border(borderStyle: BorderStyle.Thin, borderColorHex: _forest),
);
CellStyle _money({bool bold = false}) => CellStyle(
  numberFormat: _rupees,
  bold: bold,
  horizontalAlign: HorizontalAlign.Right,
);
CellStyle _total() => CellStyle(
  bold: true,
  backgroundColorHex: _mintSoft,
  topBorder: Border(borderStyle: BorderStyle.Thin, borderColorHex: _line),
);
CellStyle _totalMoney() => _total().copyWith(
  numberFormat: _rupees,
  horizontalAlignVal: HorizontalAlign.Right,
);

// ---- Helpers ---------------------------------------------------------------

void _put(Sheet s, int col, int row, CellValue value, [CellStyle? style]) {
  s.updateCell(
    CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row),
    value,
    cellStyle: style,
  );
}

double _rs(int paise) => paise / 100;

DateCellValue _day(DateTime d) =>
    DateCellValue(year: d.year, month: d.month, day: d.day);

String _period(ExportReport r) =>
    '${formatDateTime(r.from)}  to  ${formatDateTime(r.to)}';

// ---- Sheets ----------------------------------------------------------------

void _summarySheet(Sheet s, ExportReport r) {
  _put(s, 0, 0, TextCellValue('Savvo expense report'), _title());
  _put(s, 0, 1, TextCellValue('${r.title} · ${_period(r)}'), _muted());
  _put(
    s,
    0,
    2,
    TextCellValue('Generated ${formatDateTime(r.generatedAt)} on this device'),
    _muted(),
  );

  var row = 4;
  final totals = <(String, CellValue, CellStyle)>[
    (
      'Money out (spent)',
      DoubleCellValue(_rs(r.spentPaise)),
      _money(bold: true),
    ),
    ('Money in (received)', DoubleCellValue(_rs(r.receivedPaise)), _money()),
    (
      'Net (in minus out)',
      DoubleCellValue(_rs(r.netPaise)),
      _money().copyWith(
        numberFormat: NumFormat.custom(
          formatCode: r'"₹"#,##0.00;[Red]-"₹"#,##0.00',
        ),
      ),
    ),
    (
      'Payments',
      IntCellValue(r.paymentCount),
      CellStyle(horizontalAlign: HorizontalAlign.Right),
    ),
    ('Average per day', DoubleCellValue(_rs(r.averagePerDayPaise)), _money()),
  ];
  for (final (label, value, style) in totals) {
    _put(s, 0, row, TextCellValue(label), _label());
    _put(s, 1, row, value, style);
    row++;
  }

  row += 1;
  _put(s, 0, row++, TextCellValue('Spending by category'), _section());
  const headers = ['Category', 'Payments', 'Amount', 'Share'];
  for (final (i, h) in headers.indexed) {
    _put(
      s,
      i,
      row,
      TextCellValue(h),
      _header(align: i == 0 ? HorizontalAlign.Left : HorizontalAlign.Right),
    );
  }
  row++;
  for (final c in r.categories) {
    _put(s, 0, row, TextCellValue(c.category.label));
    _put(
      s,
      1,
      row,
      IntCellValue(c.count),
      CellStyle(horizontalAlign: HorizontalAlign.Right),
    );
    _put(s, 2, row, DoubleCellValue(_rs(c.paise)), _money());
    _put(
      s,
      3,
      row,
      DoubleCellValue(c.share),
      CellStyle(numberFormat: _percent, horizontalAlign: HorizontalAlign.Right),
    );
    row++;
  }
  if (r.categories.isEmpty) {
    _put(s, 0, row++, TextCellValue('No spending in this period.'), _muted());
  } else {
    _put(s, 0, row, TextCellValue('Total'), _total());
    _put(
      s,
      1,
      row,
      IntCellValue(r.paymentCount),
      _total().copyWith(horizontalAlignVal: HorizontalAlign.Right),
    );
    _put(s, 2, row, DoubleCellValue(_rs(r.spentPaise)), _totalMoney());
    _put(
      s,
      3,
      row,
      const DoubleCellValue(1),
      _total().copyWith(
        numberFormat: _percent,
        horizontalAlignVal: HorizontalAlign.Right,
      ),
    );
  }

  s
    ..setColumnWidth(0, 26)
    ..setColumnWidth(1, 16)
    ..setColumnWidth(2, 16)
    ..setColumnWidth(3, 10);
}

void _transactionsSheet(Sheet s, ExportReport r) {
  const headers = [
    'Date',
    'Time',
    'Payee',
    'Category',
    'Type',
    'Amount',
    'Logged from',
    'Note',
  ];
  for (final (i, h) in headers.indexed) {
    _put(
      s,
      i,
      0,
      TextCellValue(h),
      _header(
        align: h == 'Amount' ? HorizontalAlign.Right : HorizontalAlign.Left,
      ),
    );
  }

  var row = 1;
  for (final t in r.transactions) {
    _put(s, 0, row, _day(t.date), CellStyle(numberFormat: _date));
    _put(s, 1, row, TextCellValue(formatTime(t.date)));
    _put(s, 2, row, TextCellValue(t.payee));
    _put(s, 3, row, TextCellValue(t.category.label));
    _put(
      s,
      4,
      row,
      TextCellValue(
        '${t.isDebit ? 'Paid' : 'Received'}'
        '${t.excluded ? ' (not counted)' : ''}',
      ),
    );
    // Paid amounts are negative so a column sum gives the net change
    // (minus any "not counted" rows, which the Net row leaves out).
    _put(
      s,
      5,
      row,
      DoubleCellValue(_rs(t.isDebit ? -t.amountPaise : t.amountPaise)),
      CellStyle(
        numberFormat: NumFormat.custom(
          formatCode: r'"₹"#,##0.00;[Red]-"₹"#,##0.00',
        ),
        horizontalAlign: HorizontalAlign.Right,
      ),
    );
    _put(s, 6, row, TextCellValue(t.sourceLabel));
    _put(s, 7, row, TextCellValue(t.note ?? ''));
    row++;
  }

  if (r.transactions.isEmpty) {
    _put(s, 0, row, TextCellValue('No payments in this period.'), _muted());
  } else {
    _put(s, 0, row, TextCellValue('Net (counted)'), _total());
    for (var c = 1; c <= 7; c++) {
      if (c == 5) continue;
      _put(s, c, row, TextCellValue(''), _total());
    }
    _put(
      s,
      5,
      row,
      DoubleCellValue(_rs(r.netPaise)),
      _total().copyWith(
        numberFormat: NumFormat.custom(
          formatCode: r'"₹"#,##0.00;[Red]-"₹"#,##0.00',
        ),
        horizontalAlignVal: HorizontalAlign.Right,
      ),
    );
  }

  const widths = [14.0, 10.0, 26.0, 14.0, 10.0, 14.0, 14.0, 30.0];
  for (final (i, w) in widths.indexed) {
    s.setColumnWidth(i, w);
  }
}

void _periodSheet(Sheet s, ExportReport r) {
  final byMonth = r.groupsByMonth;
  final headers = [byMonth ? 'Month' : 'Date', 'Payments', 'Spent'];
  for (final (i, h) in headers.indexed) {
    _put(
      s,
      i,
      0,
      TextCellValue(h),
      _header(align: i == 0 ? HorizontalAlign.Left : HorizontalAlign.Right),
    );
  }
  var row = 1;
  for (final p in r.periods) {
    _put(
      s,
      0,
      row,
      _day(p.start),
      CellStyle(numberFormat: byMonth ? _month : _date),
    );
    _put(
      s,
      1,
      row,
      IntCellValue(p.count),
      CellStyle(horizontalAlign: HorizontalAlign.Right),
    );
    _put(s, 2, row, DoubleCellValue(_rs(p.paise)), _money());
    row++;
  }
  if (r.periods.isNotEmpty) {
    _put(s, 0, row, TextCellValue('Total'), _total());
    _put(
      s,
      1,
      row,
      IntCellValue(r.paymentCount),
      _total().copyWith(horizontalAlignVal: HorizontalAlign.Right),
    );
    _put(s, 2, row, DoubleCellValue(_rs(r.spentPaise)), _totalMoney());
  }
  s
    ..setColumnWidth(0, 16)
    ..setColumnWidth(1, 12)
    ..setColumnWidth(2, 16);
}
