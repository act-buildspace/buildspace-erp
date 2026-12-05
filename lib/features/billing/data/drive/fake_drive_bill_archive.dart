import 'dart:typed_data';

import '../../domain/bill.dart';
import '../../domain/bill_archive.dart';
import '../../domain/bill_archive_path.dart';
import '../../domain/drive_client.dart';
import 'drive_bill_archive.dart';

/// In-memory stand-in for [DriveBillArchive], for tests. Keeps the files it
/// was given by path, and fails on demand.
class FakeDriveBillArchive implements BillArchive {
  FakeDriveBillArchive({this.failure});

  /// When set, every save throws it.
  DriveFailure? failure;

  /// Uploaded files by path, for example `Bills/2026/September/20260926001_Asha.pdf`.
  final files = <String, Uint8List>{};

  @override
  Future<ArchiveResult> save(Bill bill, Uint8List pdf) async {
    final failed = failure;
    if (failed != null) throw failed;
    final path = BillArchivePath.forBill(
      issued: bill.issuedAt ?? DateTime.now(),
      billedTo: bill.billTo.name,
      number: bill.number ?? bill.id,
    );
    final full = [
      DriveBillArchive.rootFolder,
      ...path.folders.skip(1),
      path.fileName,
    ].join('/');
    files[full] = pdf;
    return ArchiveResult(path: full, fileId: 'drive-$full');
  }
}
