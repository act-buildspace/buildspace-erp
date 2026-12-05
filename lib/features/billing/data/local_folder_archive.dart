import 'dart:io';
import 'dart:typed_data';

import '../domain/bill.dart';
import '../domain/bill_archive.dart';
import '../domain/bill_archive_path.dart';

/// Writes `<root>/bills/<year>/<month>/<date>_<Name>.pdf`. When the same
/// person already has a bill that day, the bill number is added to the name.
class LocalFolderArchive implements BillArchive {
  LocalFolderArchive(this._root);

  /// Resolves the folder that holds `bills/`. On Windows this is Documents.
  final Future<Directory> Function() _root;

  @override
  Future<ArchiveResult> save(Bill bill, Uint8List pdf) async {
    final root = await _root();
    final issued = bill.issuedAt ?? DateTime.now();
    var path = BillArchivePath.forBill(
      issued: issued,
      billedTo: bill.billTo.name,
      number: bill.number ?? bill.id,
    );
    final folder = Directory(
      [root.path, ...path.folders].join(Platform.pathSeparator),
    );
    await folder.create(recursive: true);
    final taken = {for (final f in folder.listSync()) f.uri.pathSegments.last};
    path = BillArchivePath.forBill(
      issued: issued,
      billedTo: bill.billTo.name,
      number: bill.number ?? bill.id,
      taken: taken,
    );
    final file = File(
      '${folder.path}${Platform.pathSeparator}${path.fileName}',
    );
    await file.writeAsBytes(pdf, flush: true);
    return ArchiveResult(path: file.path);
  }
}
