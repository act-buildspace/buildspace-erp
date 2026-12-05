import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../domain/amount_in_words.dart';
import '../domain/bill.dart';
import '../domain/billing_settings.dart';
import '../domain/money.dart';

/// Bytes the template needs. Loaded from the app bundle in the app; tests pass
/// files from disk.
class BillPdfAssets {
  const BillPdfAssets({
    required this.letterhead,
    required this.wordmark,
    required this.regular,
    required this.semiBold,
    required this.bold,
  });

  final Uint8List letterhead;
  final Uint8List wordmark;
  final Uint8List regular;
  final Uint8List semiBold;
  final Uint8List bold;

  static Future<BillPdfAssets> fromBundle() async {
    Future<Uint8List> load(String path) async =>
        (await rootBundle.load(path)).buffer.asUint8List();
    return BillPdfAssets(
      letterhead: await load('assets/brand/akanksha_letterhead.png'),
      wordmark: await load('assets/brand/buildspace_wordmark.png'),
      regular: await load('assets/fonts/Manrope-Regular.ttf'),
      semiBold: await load('assets/fonts/Manrope-SemiBold.ttf'),
      bold: await load('assets/fonts/Manrope-Bold.ttf'),
    );
  }
}

// Colours from the bill template.
const _gold = PdfColor.fromInt(0xFFD9A441);
const _cream = PdfColor.fromInt(0xFFFFF6DD);
const _ink = PdfColor.fromInt(0xFF333333);
const _navy = PdfColor.fromInt(0xFF17365D);
const _muted = PdfColor.fromInt(0xFF6B6B6B);

String _qty(double q) =>
    q == q.roundToDouble() ? q.toInt().toString() : q.toString();

String _longDate(DateTime d) {
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  final l = d.toLocal();
  return '${l.day} ${months[l.month - 1]} ${l.year}';
}

/// Renders an issued bill to an A4 PDF. Pure: the same bill and settings
/// always give the same layout.
Future<Uint8List> renderBillPdf(
  Bill bill,
  BillingSettings settings,
  BillPdfAssets assets,
) async {
  pw.Font font(Uint8List b) => pw.Font.ttf(ByteData.sublistView(b));
  final theme = pw.ThemeData.withFont(
    base: font(assets.regular),
    bold: font(assets.bold),
  );
  final semi = font(assets.semiBold);
  final letterhead = pw.MemoryImage(assets.letterhead);
  final wordmark = pw.MemoryImage(assets.wordmark);

  pw.TextStyle style({
    double size = 10,
    bool bold = false,
    bool semiBold = false,
    PdfColor color = _ink,
  }) => pw.TextStyle(
    fontSize: size,
    color: color,
    font: semiBold ? semi : null,
    fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
  );

  final issued = bill.issuedAt ?? DateTime.now();
  final number = bill.number ?? 'DRAFT';
  final doc = pw.Document(
    title: 'Bill $number',
    author: BillingSettings.trustName,
    theme: theme,
  );

  pw.Widget header() => pw.Column(
    children: [
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.center,
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Image(letterhead, height: 62),
          pw.SizedBox(width: 18),
          pw.Image(wordmark, height: 40),
        ],
      ),
      pw.SizedBox(height: 6),
      pw.Container(height: 1.5, color: _gold),
      pw.SizedBox(height: 14),
    ],
  );

  pw.Widget footer(pw.Context c) => pw.Column(
    children: [
      pw.Container(height: 0.75, color: _gold),
      pw.SizedBox(height: 6),
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            '${BillingSettings.centreName}  •  $number',
            style: style(size: 8, color: _muted),
          ),
          pw.Text(
            'Page ${c.pageNumber} of ${c.pagesCount}',
            style: style(size: 8, color: _muted),
          ),
        ],
      ),
    ],
  );

  pw.Widget party(String label, BillParty p) => pw.Expanded(
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(label, style: style(size: 9, bold: true, color: _navy)),
        pw.SizedBox(height: 3),
        pw.Text(p.name, style: style(size: 11, semiBold: true)),
        if (p.address.isNotEmpty) pw.Text(p.address, style: style()),
        if (p.contact.isNotEmpty) pw.Text(p.contact, style: style()),
      ],
    ),
  );

  pw.Widget cell(
    String text, {
    bool header = false,
    pw.Alignment align = pw.Alignment.centerLeft,
  }) => pw.Container(
    alignment: align,
    padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
    child: pw.Text(
      text,
      style: header
          ? style(size: 9, bold: true, color: PdfColors.white)
          : style(size: 10),
    ),
  );

  const right = pw.Alignment.centerRight;
  const center = pw.Alignment.center;

  final table = pw.Table(
    border: pw.TableBorder.all(color: PdfColors.white, width: 1),
    columnWidths: const {
      0: pw.FixedColumnWidth(34),
      1: pw.FlexColumnWidth(4),
      2: pw.FixedColumnWidth(60),
      3: pw.FixedColumnWidth(52),
      4: pw.FixedColumnWidth(66),
      5: pw.FixedColumnWidth(76),
    },
    children: [
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: _gold),
        children: [
          cell('Sl No', header: true, align: center),
          cell('Description', header: true),
          cell('Quantity', header: true, align: right),
          cell('Unit', header: true, align: center),
          cell('Rate (₹)', header: true, align: right),
          cell('Amount (₹)', header: true, align: right),
        ],
      ),
      for (var i = 0; i < bill.lines.length; i++)
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: _cream),
          children: [
            cell('${i + 1}', align: center),
            cell(bill.lines[i].description),
            cell(
              bill.lines[i].fixedAmount ? '—' : _qty(bill.lines[i].quantity),
              align: right,
            ),
            cell(
              bill.lines[i].fixedAmount ? '—' : bill.lines[i].unit,
              align: center,
            ),
            cell(
              bill.lines[i].fixedAmount
                  ? '—'
                  : Money.format(bill.lines[i].ratePaise),
              align: right,
            ),
            cell(Money.format(bill.lines[i].amountPaise), align: right),
          ],
        ),
    ],
  );

  pw.Widget totalRow(String label, String value, {bool strong = false}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.end,
          children: [
            pw.Text(
              label,
              style: style(size: strong ? 11 : 10, bold: strong),
            ),
            pw.SizedBox(width: 18),
            pw.SizedBox(
              width: 90,
              child: pw.Text(
                value,
                textAlign: pw.TextAlign.right,
                style: style(size: strong ? 11 : 10, bold: strong),
              ),
            ),
          ],
        ),
      );

  pw.Widget image(Uint8List? bytes, {double height = 48}) => bytes == null
      ? pw.SizedBox(height: height)
      : pw.Image(pw.MemoryImage(bytes), height: height, fit: pw.BoxFit.contain);

  final instructions = bill.instructions.trim();

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(36, 30, 36, 30),
      header: (_) => header(),
      footer: footer,
      build: (_) => [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            party('Delivered to', bill.deliveredTo),
            pw.SizedBox(width: 16),
            party('Bill to', bill.billTo),
            pw.SizedBox(width: 16),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  'Bill No.',
                  style: style(size: 9, bold: true, color: _navy),
                ),
                pw.Text(number, style: style(size: 11, semiBold: true)),
                pw.SizedBox(height: 6),
                pw.Text(
                  'Date',
                  style: style(size: 9, bold: true, color: _navy),
                ),
                pw.Text(
                  _longDate(issued),
                  style: style(size: 11, semiBold: true),
                ),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 18),
        table,
        pw.SizedBox(height: 10),
        if (bill.roundOffPaise != 0)
          totalRow(
            'Round off',
            '${bill.roundOffPaise > 0 ? '+' : '-'}${Money.format(bill.roundOffPaise.abs())}',
          ),
        totalRow(
          'Total amount (inclusive of all taxes)',
          '₹ ${Money.format(bill.totalPaise)}',
          strong: true,
        ),
        pw.SizedBox(height: 8),
        pw.Text(
          amountInWords(bill.totalPaise),
          style: style(size: 10, semiBold: true, color: _navy),
        ),
        if (instructions.isNotEmpty) ...[
          pw.SizedBox(height: 16),
          pw.Text(
            'Instructions',
            style: style(size: 10, bold: true, color: _navy),
          ),
          pw.SizedBox(height: 3),
          pw.Text(instructions, style: style(size: 9.5)),
        ],
        pw.SizedBox(height: 22),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Bank details',
                    style: style(size: 10, bold: true, color: _navy),
                  ),
                  pw.SizedBox(height: 3),
                  if (settings.bankDetails.isNotEmpty)
                    pw.Text(settings.bankDetails, style: style(size: 9.5)),
                  if (settings.upiId.isNotEmpty) ...[
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'UPI ID: ${settings.upiId}',
                      style: style(size: 9.5),
                    ),
                  ],
                  if (settings.upiQr != null) ...[
                    pw.SizedBox(height: 6),
                    image(settings.upiQr, height: 72),
                  ],
                ],
              ),
            ),
            pw.SizedBox(width: 24),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text(
                  'for ${BillingSettings.trustName}',
                  style: style(size: 10, semiBold: true),
                ),
                pw.Row(
                  children: [
                    image(settings.signature, height: 44),
                    pw.SizedBox(width: 8),
                    image(settings.seal, height: 56),
                  ],
                ),
                if (settings.signatoryName.isNotEmpty)
                  pw.Text(
                    settings.signatoryName,
                    style: style(size: 10, bold: true),
                  ),
                if (settings.signatoryDesignation.isNotEmpty)
                  pw.Text(settings.signatoryDesignation, style: style(size: 9)),
                pw.Text(
                  _longDate(issued),
                  style: style(size: 9, color: _muted),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  );

  return doc.save();
}
