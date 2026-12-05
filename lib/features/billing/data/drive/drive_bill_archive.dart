import 'dart:typed_data';

import '../../domain/bill.dart';
import '../../domain/bill_archive.dart';
import '../../domain/bill_archive_path.dart';
import '../../domain/drive_client.dart';

/// Writes `Bills/<year>/<month>/<BillNo>_<Name>.pdf` in the admin's Drive:
/// the local layout with the root folder renamed.
class DriveBillArchive implements BillArchive {
  DriveBillArchive(this._drive);

  static const rootFolder = 'Bills';

  final DriveClient _drive;

  @override
  Future<ArchiveResult> save(Bill bill, Uint8List pdf) async {
    final path = BillArchivePath.forBill(
      issued: bill.issuedAt ?? DateTime.now(),
      billedTo: bill.billTo.name,
      number: bill.number ?? bill.id,
    );
    final folders = [rootFolder, ...path.folders.skip(1)];
    String? parent;
    for (final name in folders) {
      parent = await _drive.findOrCreateFolder(name, parentId: parent);
    }
    final id = await _drive.uploadPdf(
      name: path.fileName,
      parentId: parent!,
      bytes: pdf,
    );
    return ArchiveResult(
      path: [...folders, path.fileName].join('/'),
      fileId: id,
    );
  }
}
