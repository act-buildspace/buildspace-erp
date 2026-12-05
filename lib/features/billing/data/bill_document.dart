import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../domain/amount_in_words.dart';
import '../domain/bill.dart';
import '../domain/bill_instructions.dart';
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

String _shortDate(DateTime d) {
  final l = d.toLocal();
  return '${l.day.toString().padLeft(2, '0')}/'
      '${l.month.toString().padLeft(2, '0')}/${l.year}';
}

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
      pw.SizedBox(height: 8),
    ],
  );

  pw.Widget footer(pw.Context c) => pw.Center(
    child: pw.Text(
      '${BillingSettings.centreName}  •  $number  •  '
      'Page ${c.pageNumber} of ${c.pagesCount}',
      style: style(size: 9, color: _ink),
    ),
  );

  const border = PdfColor.fromInt(0xFFCBD2DC);
  final line = pw.BorderSide(color: border, width: 0.75);
  final box = pw.TableBorder(
    left: line,
    right: line,
    top: line,
    bottom: line,
    verticalInside: line,
    horizontalInside: line,
  );

  pw.Widget pad(pw.Widget child, {double v = 5, double h = 8}) => pw.Padding(
    padding: pw.EdgeInsets.symmetric(horizontal: h, vertical: v),
    child: child,
  );

  pw.Widget heading(String text) => pw.Container(
    alignment: pw.Alignment.centerLeft,
    padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    child: pw.Text(
      text,
      style: style(size: 11, bold: true, color: PdfColors.white),
    ),
  );

  pw.Widget partyCell(BillParty p) => pad(
    pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(p.name, style: style(size: 10.5, semiBold: true)),
        if (p.address.isNotEmpty)
          pw.Text(p.address, style: style(size: 10.5, semiBold: true)),
        if (p.contact.isNotEmpty)
          pw.Text(p.contact, style: style(size: 10.5, semiBold: true)),
      ],
    ),
  );

  final parties = pw.Table(
    border: box,
    children: [
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: _gold),
        children: [heading('Delivered To'), heading('Bill To')],
      ),
      pw.TableRow(
        children: [partyCell(bill.deliveredTo), partyCell(bill.billTo)],
      ),
    ],
  );

  pw.Widget labelled(String label, String value) => pad(
    pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(label, style: style(size: 9.5, bold: true, color: _navy)),
        pw.SizedBox(height: 2),
        pw.Text(value, style: style(size: 11, bold: true)),
      ],
    ),
    v: 6,
  );

  final numberAndDate = pw.Table(
    border: box,
    children: [
      pw.TableRow(
        children: [
          labelled('BILL NO.', number),
          labelled('DATE OF BILL', _shortDate(issued)),
        ],
      ),
    ],
  );

  pw.Widget cell(
    String text, {
    bool header = false,
    pw.Alignment align = pw.Alignment.centerLeft,
  }) => pw.Container(
    alignment: align,
    padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    child: pw.Text(
      text,
      style: header
          ? style(size: 10, bold: true, color: PdfColors.white)
          : style(size: 9.5),
    ),
  );

  const right = pw.Alignment.centerRight;
  const center = pw.Alignment.center;

  final items = pw.Table(
    border: box,
    columnWidths: const {
      0: pw.FixedColumnWidth(34),
      1: pw.FlexColumnWidth(4),
      2: pw.FixedColumnWidth(62),
      3: pw.FixedColumnWidth(58),
      4: pw.FixedColumnWidth(66),
      5: pw.FixedColumnWidth(78),
    },
    children: [
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: _gold),
        children: [
          cell('Sl No', header: true, align: center),
          cell('Description', header: true, align: center),
          cell('Quantity', header: true, align: center),
          cell('Unit / Per', header: true, align: center),
          cell('Rate (₹)', header: true, align: center),
          cell('Amount (₹)', header: true, align: center),
        ],
      ),
      for (var i = 0; i < bill.lines.length; i++)
        pw.TableRow(
          children: [
            cell('${i + 1}', align: center),
            cell(bill.lines[i].description),
            cell(
              bill.lines[i].fixedAmount ? '—' : _qty(bill.lines[i].quantity),
              align: center,
            ),
            cell(
              bill.lines[i].fixedAmount ? '—' : bill.lines[i].unit,
              align: right,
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

  pw.TableRow totalsRow(
    String label,
    String value, {
    bool strong = false,
    String? note,
  }) => pw.TableRow(
    decoration: const pw.BoxDecoration(color: _cream),
    children: [
      pad(
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              label,
              style: style(size: strong ? 12 : 10, bold: strong),
            ),
            if (note != null) pw.Text(note, style: style(size: 9.5)),
          ],
        ),
        v: strong ? 4 : 2,
      ),
      pad(
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            value,
            style: style(size: strong ? 12 : 10, bold: strong),
          ),
        ),
        v: strong ? 4 : 2,
      ),
    ],
  );

  final totals = pw.Table(
    border: box,
    columnWidths: const {0: pw.FlexColumnWidth(), 1: pw.FixedColumnWidth(144)},
    children: [
      if (bill.roundOffPaise != 0)
        totalsRow(
          'round off',
          '${bill.roundOffPaise > 0 ? '+' : '-'} ₹${Money.format(bill.roundOffPaise.abs())}',
        ),
      totalsRow(
        'Total Amount',
        '₹ ${Money.format(bill.totalPaise)}',
        strong: true,
        note: '(bill amount inclusive of all taxes)',
      ),
    ],
  );

  pw.Widget image(Uint8List? bytes, {double height = 48}) => bytes == null
      ? pw.SizedBox(height: height)
      : pw.Image(pw.MemoryImage(bytes), height: height, fit: pw.BoxFit.contain);

  final notes = billInstructionLines(bill);

  final instructionsPane = pw.Container(
    padding: const pw.EdgeInsets.all(10),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      mainAxisAlignment: pw.MainAxisAlignment.center,
      children: [
        pw.Text('INSTRUCTIONS', style: style(size: 10.5, bold: true)),
        pw.SizedBox(height: 4),
        for (var i = 0; i < notes.length; i++)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 3),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.SizedBox(
                  width: 18,
                  child: pw.Text('${i + 1}.', style: style(size: 9.5)),
                ),
                pw.Expanded(child: pw.Text(notes[i], style: style(size: 9.5))),
              ],
            ),
          ),
      ],
    ),
  );

  final signaturePane = pw.Container(
    padding: const pw.EdgeInsets.fromLTRB(10, 8, 10, 8),
    child: pw.Column(
      children: [
        pw.Text(
          'for ${BillingSettings.trustName}',
          style: style(size: 10.5, bold: true),
        ),
        pw.SizedBox(height: 4),
        image(settings.signature, height: 36),
        pw.SizedBox(height: 4),
        if (settings.signatoryName.isNotEmpty)
          pw.Text(settings.signatoryName, style: style(size: 11)),
        if (settings.signatoryDesignation.isNotEmpty)
          pw.Text(settings.signatoryDesignation, style: style(size: 11)),
        pw.Text(BillingSettings.trustName, style: style(size: 11)),
        pw.SizedBox(height: 6),
        image(settings.seal, height: 48),
        pw.SizedBox(height: 4),
        pw.Text('Date: ${_longDate(issued)}', style: style(size: 11)),
        pw.SizedBox(height: 8),
        pw.Container(width: 120, height: 0.75, color: _ink),
        pw.SizedBox(height: 2),
        pw.Text('Authorized Signatory', style: style(size: 10)),
      ],
    ),
  );

  final signoff = pw.Table(
    border: box,
    defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
    columnWidths: const {0: pw.FlexColumnWidth(), 1: pw.FlexColumnWidth()},
    children: [
      pw.TableRow(children: [instructionsPane, signaturePane]),
    ],
  );

  final bank = pw.Table(
    border: box,
    children: [
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: _gold),
        children: [
          pw.Center(child: heading('Bank Details')),
          pw.Center(child: heading('QR Code for UPI Payments')),
        ],
      ),
      pw.TableRow(
        children: [
          pad(
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                if (settings.bankDetails.isNotEmpty)
                  pw.Text(settings.bankDetails, style: style(size: 10)),
                if (settings.upiId.isNotEmpty)
                  pw.Text('UPI ID: ${settings.upiId}', style: style(size: 10)),
              ],
            ),
          ),
          pad(pw.Center(child: image(settings.upiQr, height: 84))),
        ],
      ),
    ],
  );

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(36, 24, 36, 24),
      header: (_) => header(),
      footer: footer,
      build: (_) => [
        parties,
        pw.SizedBox(height: 8),
        numberAndDate,
        pw.SizedBox(height: 8),
        items,
        totals,
        pw.SizedBox(height: 12),
        pw.Text(
          'AMOUNT IN WORDS',
          style: style(size: 11, bold: true, color: _gold),
        ),
        pw.SizedBox(height: 3),
        pw.Text(
          '${amountInWords(bill.totalPaise)}.',
          style: style(size: 10.5, semiBold: true, color: _muted),
        ),
        pw.SizedBox(height: 8),
        signoff,
        pw.SizedBox(height: 8),
        bank,
      ],
    ),
  );

  return doc.save();
}
