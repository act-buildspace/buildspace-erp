import 'dart:io';
import 'dart:typed_data';

import '../domain/bill.dart';
import '../domain/bill_archive.dart';
import '../domain/bill_archive_path.dart';

/// Writes `<root>/bills/<year>/<month>/<BillNo>_<Name>.pdf`.
class LocalFolderArchive implements BillArchive {
  LocalFolderArchive(this._root);

  /// Resolves the folder that holds `bills/`. On Windows this is Documents.
  final Future<Directory> Function() _root;

  @override
  Future<ArchiveResult> save(Bill bill, Uint8List pdf) async {
    final root = await _root();
    final issued = bill.issuedAt ?? DateTime.now();
    final path = BillArchivePath.forBill(
      issued: issued,
      billedTo: bill.billTo.name,
      number: bill.number ?? bill.id,
    );
    final folder = Directory(
      [root.path, ...path.folders].join(Platform.pathSeparator),
    );
    await folder.create(recursive: true);
    final file = File(
      '${folder.path}${Platform.pathSeparator}${path.fileName}',
    );
    await file.writeAsBytes(pdf, flush: true);
    return ArchiveResult(path: file.path);
  }
}
