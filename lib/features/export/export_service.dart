import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import 'excel_export.dart';
import 'export_report.dart';
import 'pdf_export.dart';

/// File types the app can export.
enum ExportFormat {
  /// .xlsx workbook: sortable, filterable, sums work.
  excel(
    'Excel',
    '.xlsx',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  ),

  /// A4 PDF: ready to read, print or send.
  pdf('PDF', '.pdf', 'application/pdf');

  const ExportFormat(this.label, this.extension, this.mimeType);

  /// Name shown in the app.
  final String label;

  /// File extension including the dot.
  final String extension;

  /// MIME type passed to the share sheet.
  final String mimeType;
}

/// Writes [report] as [format] into the app's temporary folder and returns
/// the file. Nothing leaves the device here; the user decides where it goes
/// in the share sheet.
Future<File> writeExport(ExportReport report, ExportFormat format) async {
  final bytes = switch (format) {
    ExportFormat.excel => buildExcelReport(report),
    ExportFormat.pdf => await buildPdfReport(
      report,
      regular: await _font('assets/fonts/NotoSans-Regular.ttf'),
      bold: await _font('assets/fonts/NotoSans-Bold.ttf'),
    ),
  };
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/${report.fileStem}${format.extension}');
  await file.writeAsBytes(bytes, flush: true);
  return file;
}

/// Opens the system share sheet for [file] (save to Files/Drive, send, …).
///
/// [origin] is the tapped button's rectangle in global coordinates; iPad
/// needs it to anchor the popover.
Future<ShareResult> shareExport(
  File file,
  ExportFormat format, {
  Rect? origin,
}) {
  return SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: format.mimeType)],
      subject: 'Savvo expense report',
      sharePositionOrigin: origin,
    ),
  );
}

Future<pw.Font> _font(String asset) async =>
    pw.Font.ttf(await rootBundle.load(asset));
