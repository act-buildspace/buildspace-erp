/// Where an issued bill's PDF is saved, for both the local and Drive copies:
/// `bills/<year>/<month>/<BillNo>_<Name>.pdf`.
class BillArchivePath {
  static const monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  const BillArchivePath({required this.folders, required this.fileName});

  /// `['bills', '2026', 'September']`
  final List<String> folders;
  final String fileName;

  String get relative => [...folders, fileName].join('/');

  /// `bills/<year>/<month>/<number>_<Name>.pdf`. [issued] is the issue date,
  /// [billedTo] the person or institution on the bill. The bill number is
  /// unique, so two bills never share a file name.
  static BillArchivePath forBill({
    required DateTime issued,
    required String billedTo,
    required String number,
  }) {
    final year = issued.year.toString().padLeft(4, '0');
    final month = monthNames[issued.month - 1];
    return BillArchivePath(
      folders: ['bills', year, month],
      fileName: fileNameFor(number: number, billedTo: billedTo),
    );
  }

  /// `BillNo_NameOfThePerson.pdf`, also used when saving a copy by hand.
  static String fileNameFor({
    required String number,
    required String billedTo,
  }) => '${number}_${safeName(billedTo)}.pdf';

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
