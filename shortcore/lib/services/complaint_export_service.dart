import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../data/models/short_report.dart';
import '../core/theme/app_theme.dart';

class ComplaintExportService {
  Future<File> createPdf(ShortReport report) async {
    final document = pw.Document();
    final evidence = <pw.Widget>[];
    for (final imagePath in report.evidencePaths) {
      final file = File(imagePath);
      if (!await file.exists()) {
        throw FileSystemException(
          'An attached photo could not be found.',
          imagePath,
        );
      }
      evidence.add(
        pw.Container(
          margin: const pw.EdgeInsets.only(top: 8, bottom: 12),
          height: 250,
          width: double.infinity,
          child: pw.Image(
            pw.MemoryImage(await file.readAsBytes()),
            fit: pw.BoxFit.contain,
          ),
        ),
      );
    }

    final navy = PdfColor.fromInt(AppColors.navy.toARGB32());
    final teal = PdfColor.fromInt(AppColors.teal.toARGB32());
    final muted = PdfColor.fromInt(AppColors.muted.toARGB32());
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(38),
        maxPages: 100,
        header: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 14),
          decoration: pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: teal, width: 2)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'SHORTCORE  /  COMPLAINT SUMMARY',
                style: pw.TextStyle(
                  color: navy,
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Text(
                'Prepared ${_date(DateTime.now())}',
                style: pw.TextStyle(color: muted, fontSize: 9),
              ),
            ],
          ),
        ),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          padding: const pw.EdgeInsets.only(top: 10),
          child: pw.Text(
            '${context.pageNumber} / ${context.pagesCount}',
            style: pw.TextStyle(color: muted, fontSize: 9),
          ),
        ),
        build: (context) => [
          pw.SizedBox(height: 22),
          pw.Text(
            report.summary.isEmpty ? _makeSummary(report) : report.summary,
            style: pw.TextStyle(color: navy, fontSize: 12, lineSpacing: 5),
          ),
          pw.SizedBox(height: 24),
          _heading('SHOP DETAILS', teal),
          _row('Shop', report.shopName),
          _row('Address', _join([report.address, report.area, report.city])),
          _row('Purchase date', _date(report.purchaseDate)),
          if (report.receiptNumber.isNotEmpty)
            _row('Receipt number', report.receiptNumber),
          pw.SizedBox(height: 18),
          _heading('PRODUCT AND WEIGHT', teal),
          _row('Product', report.productName),
          _row(
            'Expected weight',
            '${_number(report.expectedWeight)} ${report.unit}',
          ),
          _row(
            'Measured weight',
            '${_number(report.measuredWeight)} ${report.unit}',
          ),
          _row(
            'Suspected shortage',
            '${_number(report.calculation.shortageGrams)} g (${_number(report.calculation.percentage)}%)',
          ),
          if (!report.calculation.isShort)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 5),
              child: pw.Text(
                'The measured weight is equal to or greater than the expected weight.',
                style: pw.TextStyle(color: muted, fontSize: 9),
              ),
            ),
          if (report.notes.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            _heading('EVIDENCE NOTES', teal),
            pw.Text(
              report.notes,
              style: pw.TextStyle(color: navy, fontSize: 10, lineSpacing: 4),
            ),
          ],
          if (evidence.isNotEmpty) ...[
            pw.SizedBox(height: 18),
            _heading('ATTACHED PHOTO EVIDENCE', teal),
            ...evidence,
          ],
          pw.SizedBox(height: 18),
          pw.Text(
            'This document records a suspected weight discrepancy based on the information provided by the customer. It is not an official finding or determination.',
            style: pw.TextStyle(color: muted, fontSize: 8, lineSpacing: 3),
          ),
        ],
      ),
    );

    final documents = await getApplicationDocumentsDirectory();
    final output = File(p.join(documents.path, 'complaint-${report.id}.pdf'));
    return output.writeAsBytes(await document.save(), flush: true);
  }

  Future<void> sharePdf(ShortReport report) async {
    final file = await createPdf(report);
    await SharePlus.instance.share(
      ShareParams(
        text: 'Shortcore complaint summary for ${report.shopName}',
        files: [XFile(file.path, mimeType: 'application/pdf')],
      ),
    );
  }

  static pw.Widget _heading(String text, PdfColor teal) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 9),
    child: pw.Text(
      text,
      style: pw.TextStyle(
        color: teal,
        fontSize: 9,
        fontWeight: pw.FontWeight.bold,
        letterSpacing: 0.6,
      ),
    ),
  );

  static pw.Widget _row(String label, String value) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 6),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 118,
          child: pw.Text(label, style: const pw.TextStyle(fontSize: 9)),
        ),
        pw.Expanded(
          child: pw.Text(value, style: const pw.TextStyle(fontSize: 10)),
        ),
      ],
    ),
  );

  static String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  static String _number(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  static String _join(List<String> values) =>
      values.where((value) => value.trim().isNotEmpty).join(', ');

  static String _makeSummary(ShortReport report) {
    final location = _join([report.address, report.area, report.city]);
    final receipt = report.receiptNumber.isEmpty
        ? ''
        : ' Receipt number: ${report.receiptNumber}.';
    return 'I would like to report a suspected weight discrepancy involving ${report.productName}, purchased at ${report.shopName}${location.isEmpty ? '' : ' at $location'} on ${_date(report.purchaseDate)}. The product label indicated ${_number(report.expectedWeight)} ${report.unit}, while my measurement was ${_number(report.measuredWeight)} ${report.unit}, a suspected shortage of ${_number(report.calculation.shortageGrams)} grams (${_number(report.calculation.percentage)}%).$receipt${report.notes.isEmpty ? '' : ' My observations: ${report.notes}'} I request that the matter be reviewed.';
  }
}
