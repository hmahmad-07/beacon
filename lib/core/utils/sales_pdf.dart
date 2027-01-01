import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../resources/resources.dart';

/// One column of a [SalesTable].
class SalesColumn {
  const SalesColumn(this.name, {this.flex = 2, this.right = false});

  final String name;
  final double flex;

  /// Numbers stand at the right.
  final bool right;
}

class SalesTable {
  const SalesTable(this.title, this.columns, this.rows, {this.total});

  final String title;
  final List<SalesColumn> columns;
  final List<List<String>> rows;

  /// A last row in bold.
  final List<String>? total;
}

/// A sales report as a PDF in the app's own look: the business, the period,
/// the main figures and any number of tables. The figures are the ones on
/// screen, from the ERP.
class SalesPdf {
  const SalesPdf({
    required this.business,
    required this.title,
    required this.period,
    required this.color,
    required this.facts,
    required this.tables,
    this.note,
  });

  final String business;
  final String title;
  final String period;

  /// The business's colour (ARGB).
  final int color;
  final List<(String, String)> facts;
  final List<SalesTable> tables;
  final String? note;

  /// `Paani-client-balances-December-2026.pdf`
  String get fileName =>
      '${'$business $title $period'.replaceAll(RegExp('[^A-Za-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '')}.pdf';

  static final _ink = PdfColor.fromInt(AppColor.pdfInk.toARGB32());
  static final _muted = PdfColor.fromInt(AppColor.pdfMuted.toARGB32());
  static final _line = PdfColor.fromInt(AppColor.pdfLine.toARGB32());
  static final _zebra = PdfColor.fromInt(AppColor.pdfZebra.toARGB32());

  /// Old records may hold signs that the font does not have.
  static String clean(String text) => text.replaceAll(RegExp('[^\\x20-\\x7E\\u00A0-\\u017F–—·×−’]'), '?');

  Future<Uint8List> build() async {
    Future<pw.Font> font(String weight) async => pw.Font.ttf(await rootBundle.load(AppImage.fontFile(weight)));
    final theme = pw.ThemeData.withFont(base: await font('400'), bold: await font('700'));
    final brand = PdfColor.fromInt(color);
    final made = DateFormat('dd MMM yyyy, h:mm a').format(DateTime.now());
    pw.TextStyle style(double size, {PdfColor? color, bool bold = false}) =>
        pw.TextStyle(fontSize: size, color: color ?? _ink, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal);

    final pdf = pw.Document(title: '$business: $title', author: 'PARC', theme: theme);
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(30, 28, 30, 24),
        maxPages: 1000,
        header: (context) => context.pageNumber == 1
            ? pw.SizedBox()
            : pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 10),
                child: pw.Text(clean('$business · $title · $period'), style: style(8, color: _muted)),
              ),
        footer: (context) => pw.Padding(
          padding: const pw.EdgeInsets.only(top: 8),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Made on $made', style: style(7.5, color: _muted)),
              pw.Text('Page ${context.pageNumber} of ${context.pagesCount}', style: style(7.5, color: _muted)),
            ],
          ),
        ),
        build: (context) => [
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(color: brand, borderRadius: pw.BorderRadius.circular(10)),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(clean(business), style: style(10, color: PdfColors.white)),
                pw.SizedBox(height: 3),
                pw.Text(clean(title), style: style(18, color: PdfColors.white, bold: true)),
                pw.SizedBox(height: 3),
                pw.Text(clean(period), style: style(10, color: PdfColors.white)),
              ],
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Row(
            children: [
              for (final (i, (label, value)) in facts.indexed) ...[
                if (i > 0) pw.SizedBox(width: 8),
                pw.Expanded(
                  child: pw.Container(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: _line, width: .8),
                      borderRadius: pw.BorderRadius.circular(8),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(clean(label), style: style(7.5, color: _muted), maxLines: 1),
                        pw.SizedBox(height: 2),
                        pw.FittedBox(
                          fit: pw.BoxFit.scaleDown,
                          child: pw.Text(clean(value), style: style(12, bold: true)),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (note != null) ...[pw.SizedBox(height: 8), pw.Text(clean(note!), style: style(8, color: _muted))],
          for (final t in tables) ...[
            // Never a table's title and head alone at the end of a page.
            pw.NewPage(freeSpace: 90),
            pw.SizedBox(height: 16),
            pw.Text(clean(t.title), style: style(12, bold: true)),
            pw.SizedBox(height: 6),
            if (t.rows.isEmpty)
              pw.Text('Nothing in this period.', style: style(9, color: _muted))
            else
              _table(t, brand, style),
          ],
        ],
      ),
    );
    return pdf.save();
  }

  pw.Widget _table(SalesTable t, PdfColor brand, pw.TextStyle Function(double, {PdfColor color, bool bold}) style) {
    pw.TableRow row(List<String> cells, {bool head = false, bool bold = false, PdfColor? fill}) => pw.TableRow(
      repeat: head,
      decoration: pw.BoxDecoration(color: head ? brand : fill),
      children: [
        for (final (i, c) in t.columns.indexed)
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4.5),
            child: pw.Text(
              clean(i < cells.length ? cells[i] : ''),
              textAlign: c.right ? pw.TextAlign.right : pw.TextAlign.left,
              style: style(8.2, color: head ? PdfColors.white : _ink, bold: head || bold),
            ),
          ),
      ],
    );
    return pw.Table(
      columnWidths: {for (final (i, c) in t.columns.indexed) i: pw.FlexColumnWidth(c.flex)},
      border: pw.TableBorder(
        horizontalInside: pw.BorderSide(color: _line, width: .5),
        bottom: pw.BorderSide(color: _line, width: .8),
      ),
      children: [
        row([for (final c in t.columns) c.name], head: true),
        for (final (i, r) in t.rows.indexed) row(r, fill: i.isOdd ? _zebra : null),
        if (t.total != null) row(t.total!, bold: true, fill: _line),
      ],
    );
  }
}
