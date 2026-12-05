import 'dart:typed_data';

import 'bill.dart';

class ArchiveResult {
  const ArchiveResult({required this.path});

  /// Where the copy was written, shown to the admin after issue.
  final String path;
}

/// Saves an issued bill's PDF. The local adapter writes
/// `bills/<year>/<month>/` under Documents; Drive follows the same layout.
abstract interface class BillArchive {
  Future<ArchiveResult> save(Bill bill, Uint8List pdf);
}
