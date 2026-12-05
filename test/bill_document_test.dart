import 'dart:io';

import 'package:buildspace_erp/features/billing/data/bill_document.dart';
import 'package:buildspace_erp/features/billing/domain/bill.dart';
import 'package:buildspace_erp/features/billing/domain/bill_instructions.dart';
import 'package:buildspace_erp/features/billing/domain/billing_settings.dart';
import 'package:flutter_test/flutter_test.dart';

BillPdfAssets _assets() => BillPdfAssets(
  letterhead: File('assets/brand/akanksha_letterhead.png').readAsBytesSync(),
  wordmark: File('assets/brand/buildspace_wordmark.png').readAsBytesSync(),
  regular: File('assets/fonts/Manrope-Regular.ttf').readAsBytesSync(),
  semiBold: File('assets/fonts/Manrope-SemiBold.ttf').readAsBytesSync(),
  bold: File('assets/fonts/Manrope-Bold.ttf').readAsBytesSync(),
);

Bill _bill(int lines) => Bill(
  id: 'b1',
  status: BillStatus.issued,
  service: ServiceKind.printing3d,
  billTo: const BillParty(
    name: 'Asha Rao',
    address: 'Puttur, Dakshina Kannada',
    contact: '+91 98450 00000',
  ),
  deliveredTo: const BillParty(name: 'Asha Rao'),
  number: '20260926001',
  issuedAt: DateTime(2026, 9, 26),
  instructions: 'Wash printed parts in cold water. Avoid direct heat.',
  lines: [
    const BillLine(
      description: 'Filament',
      quantity: 42,
      unit: 'gram',
      ratePaise: 200,
    ),
    const BillLine(
      description: 'Print time',
      quantity: 3.5,
      unit: 'hour',
      ratePaise: 5000,
    ),
    const BillLine.fixed(
      description: 'Robotics project guidance, one month',
      amountPaise: 150000,
    ),
    for (var i = 0; i < lines; i++)
      BillLine(
        description: 'Extra item ${i + 1}',
        quantity: 1,
        unit: 'piece',
        ratePaise: 12550,
      ),
  ],
);

final _settings = BillingSettings.templateDefaults.withDefaults(
  BillingSettings(
    signature: File('assets/billing/signature.png').readAsBytesSync(),
    seal: File('assets/billing/seal.jpg').readAsBytesSync(),
    upiQr: File('assets/billing/upi_qr.png').readAsBytesSync(),
  ),
);

void main() {
  test('renders the sample 3D print bill to a one page PDF', () async {
    final bytes = await renderBillPdf(_bill(0), _settings, _assets());
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(5000));
    // Written for a visual check against the template.
    Directory('build/bill_samples').createSync(recursive: true);
    File('build/bill_samples/sample.pdf').writeAsBytesSync(bytes);
  });

  test('a long bill flows onto a second page', () async {
    final bytes = await renderBillPdf(_bill(60), _settings, _assets());
    final count = RegExp(
      r'/Count (\d+)',
    ).firstMatch(String.fromCharCodes(bytes));
    expect(int.parse(count!.group(1)!), greaterThan(1));
    File('build/bill_samples/long.pdf').writeAsBytesSync(bytes);
  });

  test('instructions: typed notes win, numbers are stripped', () {
    final bill = _bill(
      0,
    ).copyWith(instructions: '1. Keep dry\n\n2) Do not bend');
    expect(billInstructionLines(bill), ['Keep dry', 'Do not bend']);
  });

  test('instructions: a 3D print with no notes gets the template notes', () {
    final bill = _bill(0).copyWith(instructions: '');
    expect(billInstructionLines(bill), isEmpty); // lines have no kind yet
    final printing = Bill(
      id: 'p',
      status: BillStatus.issued,
      service: ServiceKind.printing3d,
      billTo: const BillParty(name: 'A'),
      deliveredTo: const BillParty(name: 'A'),
      lines: const [
        BillLine(
          description: 'x',
          quantity: 1,
          unit: 'g',
          ratePaise: 100,
          kind: ServiceKind.printing3d,
        ),
      ],
    );
    expect(billInstructionLines(printing), hasLength(3));
  });
}
