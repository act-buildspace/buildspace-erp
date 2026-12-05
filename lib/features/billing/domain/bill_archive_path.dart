/// Where an issued bill's PDF is saved, for both the local and Drive copies:
/// `bills/<year>/<month>/<year>-<month>-<day>_<Name>.pdf`.
class BillArchivePath {
  const BillArchivePath({required this.folders, required this.fileName});

  /// `['bills', '2026', '09']`
  final List<String> folders;
  final String fileName;

  String get relative => [...folders, fileName].join('/');

  /// [issued] is the issue date. [billedTo] is the person or institution on
  /// the bill. When [taken] already holds the plain name, the bill number is
  /// appended so nothing is overwritten.
  static BillArchivePath forBill({
    required DateTime issued,
    required String billedTo,
    required String number,
    Set<String> taken = const {},
  }) {
    final year = issued.year.toString().padLeft(4, '0');
    final month = issued.month.toString().padLeft(2, '0');
    final day = issued.day.toString().padLeft(2, '0');
    final name = safeName(billedTo);
    final plain = '$year-$month-${day}_$name.pdf';
    final fileName = taken.contains(plain)
        ? '$year-$month-${day}_${name}_$number.pdf'
        : plain;
    return BillArchivePath(folders: ['bills', year, month], fileName: fileName);
  }

  /// Removes characters Windows and Drive dislike and turns spaces into hyphens.
  static String safeName(String raw) {
    final cleaned = raw
        .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), '')
        .trim()
        .replaceAll(RegExp(r'\s+'), '-')
        .replaceAll(RegExp(r'-{2,}'), '-')
        .replaceAll(RegExp(r'^[-.]+|[-.]+$'), '');
    if (cleaned.isEmpty) return 'Bill';
    return cleaned.length > 60 ? cleaned.substring(0, 60) : cleaned;
  }
}
