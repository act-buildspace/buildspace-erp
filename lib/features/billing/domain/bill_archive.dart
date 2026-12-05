import 'dart:typed_data';

import 'bill.dart';

class ArchiveResult {
  const ArchiveResult({required this.path, this.fileId});

  /// Where the copy was written, shown to the admin after issue.
  final String path;

  /// The Drive file id. Null for the local copy.
  final String? fileId;
}

/// Saves an issued bill's PDF. The local adapter writes
/// `bills/<year>/<month>/` under Documents; the Drive adapter writes
/// `Bills/<year>/<month>/` in the admin's Drive.
abstract interface class BillArchive {
  Future<ArchiveResult> save(Bill bill, Uint8List pdf);
}
