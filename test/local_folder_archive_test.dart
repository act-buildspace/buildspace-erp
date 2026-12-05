import 'dart:io';
import 'dart:typed_data';

import 'package:buildspace_erp/features/billing/data/local_folder_archive.dart';
import 'package:buildspace_erp/features/billing/domain/bill.dart';
import 'package:flutter_test/flutter_test.dart';

Bill _bill(String number, String name) => Bill(
  id: number,
  status: BillStatus.issued,
  service: ServiceKind.printing3d,
  billTo: BillParty(name: name),
  deliveredTo: BillParty(name: name),
  lines: const [],
  number: number,
  issuedAt: DateTime(2026, 9, 26),
);

String _slashes(String path) => path.split(Platform.pathSeparator).join('/');

void main() {
  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('bills_test'));
  tearDown(() => root.deleteSync(recursive: true));

  test('writes into bills/year/month with the dated name', () async {
    final archive = LocalFolderArchive(() async => root);
    final result = await archive.save(
      _bill('20260926001', 'Asha Rao'),
      Uint8List.fromList([1, 2, 3]),
    );
    expect(
      _slashes(result.path),
      endsWith('bills/2026/09/2026-09-26_Asha-Rao.pdf'),
    );
    expect(File(result.path).readAsBytesSync(), [1, 2, 3]);
  });

  test('a second bill for the same person that day keeps both files', () async {
    final archive = LocalFolderArchive(() async => root);
    final first = await archive.save(
      _bill('20260926001', 'Asha Rao'),
      Uint8List(1),
    );
    final second = await archive.save(
      _bill('20260926002', 'Asha Rao'),
      Uint8List(2),
    );
    expect(first.path, isNot(second.path));
    expect(second.path, endsWith('2026-09-26_Asha-Rao_20260926002.pdf'));
    expect(File(first.path).existsSync(), isTrue);
  });
}
