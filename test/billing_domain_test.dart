import 'package:buildspace_erp/features/billing/domain/amount_in_words.dart';
import 'package:buildspace_erp/features/billing/domain/bill.dart';
import 'package:buildspace_erp/features/billing/domain/bill_archive_path.dart';
import 'package:buildspace_erp/features/billing/domain/money.dart';
import 'package:buildspace_erp/features/billing/domain/service_job.dart';
import 'package:flutter_test/flutter_test.dart';

Bill _bill(List<BillLine> lines) => Bill(
  id: 'b1',
  status: BillStatus.draft,
  service: ServiceKind.printing3d,
  billTo: const BillParty(name: 'Asha Rao'),
  deliveredTo: const BillParty(name: 'Asha Rao'),
  lines: lines,
);

void main() {
  serviceJobTests();
  mixedBillTests();
  group('Money', () {
    test('parses typed amounts into paise', () {
      expect(Money.parsePaise('50'), 5000);
      expect(Money.parsePaise('₹1,250.5'), 125050);
      expect(Money.parsePaise('0.07'), 7);
      expect(Money.parsePaise('abc'), isNull);
      expect(Money.parsePaise('-5'), isNull);
      expect(Money.parsePaise('1.234'), isNull);
    });

    test('formats with Indian digit grouping', () {
      expect(Money.format(0), '0.00');
      expect(Money.format(99900), '999.00');
      expect(Money.format(123456700), '12,34,567.00');
      expect(Money.formatRupees(125050), '₹1,250.50');
    });
  });

  group('amountInWords', () {
    test('small and round numbers', () {
      expect(amountInWords(0), 'Rupees Zero Only');
      expect(amountInWords(1900), 'Rupees Nineteen Only');
      expect(amountInWords(10000), 'Rupees One Hundred Only');
    });

    test('Indian system units', () {
      expect(
        amountInWords(125000),
        'Rupees One Thousand Two Hundred Fifty Only',
      );
      expect(amountInWords(10000000), 'Rupees One Lakh Only');
      expect(
        amountInWords(1234567800),
        'Rupees One Crore Twenty Three Lakh Forty Five Thousand '
        'Six Hundred Seventy Eight Only',
      );
    });

    test('includes paise', () {
      expect(amountInWords(125050), contains('and Paise Fifty Only'));
    });
  });

  group('Bill totals', () {
    test('sample 3D print: Rs 2 per gram and Rs 50 per hour', () {
      final bill = _bill(const [
        BillLine(
          description: 'Filament',
          quantity: 42,
          unit: 'gram',
          ratePaise: 200,
        ),
        BillLine(
          description: 'Print time',
          quantity: 3.5,
          unit: 'hour',
          ratePaise: 5000,
        ),
      ]);
      expect(bill.lines[0].amountPaise, 8400);
      expect(bill.lines[1].amountPaise, 17500);
      expect(bill.subtotalPaise, 25900);
      expect(bill.totalPaise, 25900);
      expect(bill.roundOffPaise, 0);
    });

    test('rounds the total to the nearest rupee', () {
      final up = _bill(const [
        BillLine(description: 'a', quantity: 1, unit: 'u', ratePaise: 10050),
      ]);
      expect(up.totalPaise, 10100);
      expect(up.roundOffPaise, 50);
      final down = _bill(const [
        BillLine(description: 'a', quantity: 1, unit: 'u', ratePaise: 10049),
      ]);
      expect(down.totalPaise, 10000);
      expect(down.roundOffPaise, -49);
    });

    test('a draft lists what is missing', () {
      final empty = _bill(const []);
      expect(empty.problems, ['Add at least one item.']);
      final blank = _bill(const [
        BillLine(description: ' ', quantity: 0, unit: 'u', ratePaise: 100),
      ]);
      expect(blank.problems, hasLength(3));
    });

    test('round trips through a map', () {
      const line = BillLine(
        description: 'Filament',
        quantity: 2.5,
        unit: 'gram',
        ratePaise: 200,
      );
      final copy = BillLine.fromMap(line.toMap());
      expect(copy.amountPaise, line.amountPaise);
      expect(copy.unit, 'gram');
    });
  });

  group('BillNumber', () {
    test('is the date plus a three digit sequence', () {
      final d = DateTime(2026, 9, 26);
      expect(BillNumber.format(d, 1), '20260926001');
      expect(BillNumber.format(d, 42), '20260926042');
      expect(BillNumber.counterId(d), 'bill-20260926');
    });
  });

  group('BillArchivePath', () {
    final issued = DateTime(2026, 9, 26);

    test('uses year and month folders and the dated name', () {
      final p = BillArchivePath.forBill(
        issued: issued,
        billedTo: 'Asha Rao',
        number: '20260926001',
      );
      expect(p.relative, 'bills/2026/09/2026-09-26_Asha-Rao.pdf');
    });

    test('appends the bill number when the name is taken', () {
      final p = BillArchivePath.forBill(
        issued: issued,
        billedTo: 'Asha Rao',
        number: '20260926002',
        taken: {'2026-09-26_Asha-Rao.pdf'},
      );
      expect(p.fileName, '2026-09-26_Asha-Rao_20260926002.pdf');
    });

    test('removes characters Windows and Drive dislike', () {
      expect(
        BillArchivePath.safeName('St. Mary\'s / School: A*B?'),
        "St.-Mary's-School-AB",
      );
      expect(BillArchivePath.safeName('   '), 'Bill');
    });
  });
}

void serviceJobTests() {
  group('ServiceJob', () {
    test('3D print: hours and grams per item, two items, discount', () {
      const job = ServiceJob(
        kind: ServiceKind.printing3d,
        items: 2,
        hours: 3.5,
        grams: 42,
        discountPaise: 1800,
      );
      expect(job.perItemPaise, 25900);
      expect(job.grossPaise, 51800);
      expect(job.ratePaise, 25000);
      final line = job.toLine();
      expect(line.quantity, 2);
      expect(line.amountPaise, 50000);
      expect(line.description, contains('3.5 h print time'));
      expect(line.description, contains('42 g filament'));
      expect(line.description, contains('discount'));
    });

    test('laser engraving: hours plus the cost of each item', () {
      const job = ServiceJob(
        kind: ServiceKind.laserEngraving,
        items: 3,
        hours: 1,
        itemCostPaise: 15000,
      );
      expect(job.perItemPaise, 20000);
      expect(job.toLine().amountPaise, 60000);
    });

    test('a typed rate after discount wins over the discount', () {
      const job = ServiceJob(
        kind: ServiceKind.printing3d,
        items: 2,
        hours: 1,
        discountPaise: 5000,
        rateAfterDiscountPaise: 4000,
      );
      expect(job.ratePaise, 4000);
      expect(job.toLine().amountPaise, 8000);
    });

    test('a discount larger than the job never goes below zero', () {
      const job = ServiceJob(
        kind: ServiceKind.printing3d,
        hours: 1,
        discountPaise: 999999,
      );
      expect(job.ratePaise, 0);
    });

    test('only printing and engraving are jobs', () {
      expect(ServiceJob.supports(ServiceKind.projectGuidance), isFalse);
      expect(ServiceJob.supports(ServiceKind.laserEngraving), isTrue);
    });
  });

  test('a fixed amount line has no quantity and round trips', () {
    const line = BillLine.fixed(description: 'Guidance', amountPaise: 150000);
    expect(line.amountPaise, 150000);
    final copy = BillLine.fromMap(line.toMap());
    expect(copy.fixedAmount, isTrue);
    expect(copy.amountPaise, 150000);
  });

  test('a zero total cannot be issued', () {
    final bill = _bill(const [
      BillLine.fixed(description: 'Guidance', amountPaise: 0),
    ]);
    expect(bill.problems, contains('The bill total is zero.'));
  });
}

void mixedBillTests() {
  test('a bill with one service keeps it; several become "several"', () {
    const print = BillLine(
      description: 'p',
      quantity: 1,
      unit: 'item',
      ratePaise: 100,
      kind: ServiceKind.printing3d,
    );
    const guidance = BillLine.fixed(
      description: 'g',
      amountPaise: 100,
      kind: ServiceKind.projectGuidance,
    );
    expect(Bill.serviceFor(const [print, print]), ServiceKind.printing3d);
    expect(Bill.serviceFor(const [print, guidance]), ServiceKind.mixed);
    expect(Bill.serviceFor(const []), ServiceKind.other);
  });

  test('a job line keeps its inputs through a map', () {
    final line = const ServiceJob(
      kind: ServiceKind.printing3d,
      items: 2,
      hours: 3.5,
      grams: 42,
    ).toLine();
    final copy = BillLine.fromMap(line.toMap());
    expect(copy.kind, ServiceKind.printing3d);
    expect(copy.job?.items, 2);
    expect(copy.job?.grams, 42);
  });

  test('a job description appears on the line and survives a round trip', () {
    const job = ServiceJob(
      kind: ServiceKind.printing3d,
      hours: 2,
      grams: 10,
      title: 'Chassis bracket',
    );
    final line = job.toLine();
    expect(line.description, startsWith('3D printing - Chassis bracket: 2 h'));
    final back = ServiceJob.fromMap(ServiceKind.printing3d, job.toMap());
    expect(back.title, 'Chassis bracket');
  });
}
