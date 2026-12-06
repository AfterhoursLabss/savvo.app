import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/format/currency.dart';
import '../../core/format/date.dart';
import '../../widgets/savvo_wordmark.dart';
import 'export_report.dart';

const _mint = PdfColor.fromInt(0xFFA8E6CF);
const _mintSoft = PdfColor.fromInt(0xFFE8F7F0);
const _deep = PdfColor.fromInt(0xFF17785A);
const _forest = PdfColor.fromInt(0xFF0F3D2E);
const _ink = PdfColor.fromInt(0xFF1C1C1E);
const _grey = PdfColor.fromInt(0xFF6C6C70);
const _line = PdfColor.fromInt(0xFFE5E5EA);
const _track = PdfColor.fromInt(0xFFF2F2F7);

const _markSvg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">'
    '<path d="M6.165 34.928L24.598 43.343 53.578 17.496A26 26 0 0 0 '
    '6.165 34.928Z" fill="#A8E6CF"/>'
    '<path d="M7.409 40.443L25.402 48.657 55.804 21.542A26 26 0 1 1 '
    '7.409 40.443Z" fill="#17785A"/></svg>';

/// Builds an A4 PDF for [report] and returns its bytes.
///
/// Layout: brand header and period, four summary tiles, spending by
/// category (with share bars), a per-day or per-month table, then every
/// payment oldest first. Long tables continue across pages; each page has a
/// footer with page numbers.
///
/// [regular] and [bold] must contain the ₹ glyph (the app bundles Noto Sans);
/// the PDF standard fonts do not.
Future<Uint8List> buildPdfReport(
  ExportReport report, {
  required pw.Font regular,
  required pw.Font bold,
}) {
  final doc = pw.Document(
    title: 'Savvo expense report',
    author: 'Savvo',
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
  );

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(36, 36, 36, 40),
      footer: (context) => _footer(context),
      build: (context) => [
        _header(report),
        pw.SizedBox(height: 18),
        _summary(report),
        pw.SizedBox(height: 22),
        if (report.isEmpty)
          pw.Text(
            'No payments in this period.',
            style: const pw.TextStyle(color: _grey, fontSize: 12),
          )
        else ...[
          _sectionTitle('Spending by category'),
          _categoryTable(report),
          pw.SizedBox(height: 22),
          _sectionTitle(report.groupsByMonth ? 'By month' : 'By day'),
          _periodTable(report),
          pw.SizedBox(height: 22),
          _sectionTitle('All payments'),
          _transactionsTable(report),
        ],
      ],
    ),
  );
  return doc.save();
}

pw.Widget _header(ExportReport r) {
  return pw.Container(
    padding: const pw.EdgeInsets.all(16),
    decoration: const pw.BoxDecoration(
      color: _mint,
      borderRadius: pw.BorderRadius.all(pw.Radius.circular(12)),
    ),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Container(
          width: 40,
          height: 40,
          padding: const pw.EdgeInsets.all(5),
          decoration: const pw.BoxDecoration(
            color: PdfColors.white,
            borderRadius: pw.BorderRadius.all(pw.Radius.circular(9)),
          ),
          child: pw.SvgImage(svg: _markSvg),
        ),
        pw.SizedBox(width: 10),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              children: [
                pw.Text(
                  'savvo',
                  style: pw.TextStyle(
                    fontSize: 22,
                    fontWeight: pw.FontWeight.bold,
                    color: _forest,
                    letterSpacing: -0.6,
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.Container(width: 1, height: 16, color: _deep),
                pw.SizedBox(width: 6),
                pw.Text(
                  SavvoWordmark.descriptor,
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                    color: _deep,
                  ),
                ),
              ],
            ),
            pw.Text(
              'Expense report · ${r.title}',
              style: const pw.TextStyle(fontSize: 11, color: _forest),
            ),
          ],
        ),
        pw.Spacer(),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              '${formatDateTime(r.from)} to',
              style: const pw.TextStyle(fontSize: 10, color: _forest),
            ),
            pw.Text(
              formatDateTime(r.to),
              style: const pw.TextStyle(fontSize: 10, color: _forest),
            ),
          ],
        ),
      ],
    ),
  );
}

pw.Widget _summary(ExportReport r) {
  pw.Widget tile(String label, String value, {bool hero = false}) =>
      pw.Expanded(
        flex: hero ? 3 : 2,
        child: pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            color: hero ? _mintSoft : _track,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10)),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                label,
                style: const pw.TextStyle(fontSize: 9, color: _grey),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                value,
                style: pw.TextStyle(
                  fontSize: hero ? 22 : 14,
                  fontWeight: pw.FontWeight.bold,
                  color: hero ? _forest : _ink,
                ),
              ),
            ],
          ),
        ),
      );

  return pw.Row(
    children: [
      tile('Money out', formatRupees(r.spentPaise), hero: true),
      pw.SizedBox(width: 8),
      tile('Money in', formatRupees(r.receivedPaise)),
      pw.SizedBox(width: 8),
      tile('Net', formatSignedRupees(r.netPaise)),
      pw.SizedBox(width: 8),
      tile('Average per day', formatRupees(r.averagePerDayPaise)),
    ],
  );
}

pw.Widget _sectionTitle(String text) => pw.Padding(
  padding: const pw.EdgeInsets.only(bottom: 8),
  child: pw.Text(
    text,
    style: pw.TextStyle(
      fontSize: 13,
      fontWeight: pw.FontWeight.bold,
      color: _forest,
    ),
  ),
);

pw.TextStyle get _th =>
    pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: _forest);
const _td = pw.TextStyle(fontSize: 9.5, color: _ink);
const _tdMuted = pw.TextStyle(fontSize: 9, color: _grey);

pw.Widget _cell(String text, {pw.TextStyle? style, bool right = false}) =>
    pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: pw.Align(
        alignment: right ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
        child: pw.Text(text, style: style ?? _td),
      ),
    );

pw.TableRow _headRow(List<String> labels, Set<int> rightCols) => pw.TableRow(
  decoration: const pw.BoxDecoration(color: _mint),
  repeat: true,
  children: [
    for (final (i, l) in labels.indexed)
      _cell(l, style: _th, right: rightCols.contains(i)),
  ],
);

pw.TableRow _totalRow(List<String> values, Set<int> rightCols) => pw.TableRow(
  decoration: const pw.BoxDecoration(color: _mintSoft),
  children: [
    for (final (i, v) in values.indexed)
      _cell(
        v,
        style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold),
        right: rightCols.contains(i),
      ),
  ],
);

const _rowBorder = pw.TableBorder(
  horizontalInside: pw.BorderSide(color: _line, width: 0.5),
);

pw.Widget _categoryTable(ExportReport r) {
  const right = {1, 2};
  const barWidth = 150.0;
  // Bars are scaled to the biggest category so differences are visible.
  final maxShare = r.categories.isEmpty ? 1.0 : r.categories.first.share;
  return pw.Table(
    border: _rowBorder,
    columnWidths: const {
      0: pw.FlexColumnWidth(2.2),
      1: pw.FlexColumnWidth(1),
      2: pw.FlexColumnWidth(1.5),
      3: pw.FlexColumnWidth(3),
    },
    children: [
      _headRow(['Category', 'Payments', 'Amount', 'Share'], right),
      for (final c in r.categories)
        pw.TableRow(
          verticalAlignment: pw.TableCellVerticalAlignment.middle,
          children: [
            _cell(c.category.label),
            _cell('${c.count}', right: true),
            _cell(formatRupees(c.paise), right: true),
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 6),
              child: pw.Row(
                children: [
                  pw.Stack(
                    children: [
                      pw.Container(height: 6, width: barWidth, color: _track),
                      pw.Container(
                        height: 6,
                        width: maxShare == 0
                            ? 0
                            : barWidth * c.share / maxShare,
                        color: _deep,
                      ),
                    ],
                  ),
                  pw.Spacer(),
                  pw.SizedBox(width: 6),
                  pw.SizedBox(
                    width: 34,
                    child: pw.Text(
                      '${(c.share * 100).toStringAsFixed(1)}%',
                      style: _tdMuted,
                      textAlign: pw.TextAlign.right,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      _totalRow([
        'Total',
        '${r.paymentCount}',
        formatRupees(r.spentPaise),
        '100%',
      ], right),
    ],
  );
}

pw.Widget _periodTable(ExportReport r) {
  const right = {1, 2};
  String label(DateTime d) => r.groupsByMonth
      ? '${formatMonth(d)} ${d.year}'
      : formatDateTime(d).split(',').first;
  return pw.Table(
    border: _rowBorder,
    columnWidths: const {
      0: pw.FlexColumnWidth(2),
      1: pw.FlexColumnWidth(1),
      2: pw.FlexColumnWidth(1.4),
    },
    children: [
      _headRow([
        r.groupsByMonth ? 'Month' : 'Date',
        'Payments',
        'Spent',
      ], right),
      for (final p in r.periods)
        pw.TableRow(
          children: [
            _cell(label(p.start)),
            _cell('${p.count}', right: true),
            _cell(formatRupees(p.paise), right: true),
          ],
        ),
      _totalRow([
        'Total',
        '${r.paymentCount}',
        formatRupees(r.spentPaise),
      ], right),
    ],
  );
}

pw.Widget _transactionsTable(ExportReport r) {
  const right = {4};
  return pw.Table(
    border: _rowBorder,
    columnWidths: const {
      0: pw.FlexColumnWidth(1.6),
      1: pw.FlexColumnWidth(2.6),
      2: pw.FlexColumnWidth(1.4),
      3: pw.FlexColumnWidth(2),
      4: pw.FlexColumnWidth(1.4),
    },
    children: [
      _headRow(['Date', 'Payee', 'Category', 'Note', 'Amount'], right),
      for (final t in r.transactions)
        pw.TableRow(
          children: [
            _cell(formatDateTime(t.date), style: _tdMuted),
            _cell(t.payee),
            _cell(
              t.excluded
                  ? '${t.category.label} (not counted)'
                  : t.category.label,
            ),
            _cell(t.note ?? '', style: _tdMuted),
            _cell(
              formatSignedRupees(
                t.isDebit ? -t.amountPaise : t.amountPaise,
                showPaise: true,
              ),
              style: t.isDebit
                  ? _td
                  : pw.TextStyle(
                      fontSize: 9.5,
                      color: _deep,
                      fontWeight: pw.FontWeight.bold,
                    ),
              right: true,
            ),
          ],
        ),
      _totalRow([
        'Net',
        '',
        '',
        '',
        formatSignedRupees(r.netPaise, showPaise: true),
      ], right),
    ],
  );
}

pw.Widget _footer(pw.Context context) {
  return pw.Container(
    margin: const pw.EdgeInsets.only(top: 10),
    padding: const pw.EdgeInsets.only(top: 6),
    decoration: const pw.BoxDecoration(
      border: pw.Border(top: pw.BorderSide(color: _line, width: 0.5)),
    ),
    child: pw.Row(
      children: [
        pw.Text(
          'Savvo · ${SavvoWordmark.descriptor} · Made on your device; your data never left it.',
          style: const pw.TextStyle(fontSize: 8, color: _grey),
        ),
        pw.Spacer(),
        pw.Text(
          'Page ${context.pageNumber} of ${context.pagesCount}',
          style: const pw.TextStyle(fontSize: 8, color: _grey),
        ),
      ],
    ),
  );
}
