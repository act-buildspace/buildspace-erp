/// Money is held in paise (whole numbers) so totals never drift.
class Money {
  const Money._();

  /// Parses what a person types ("1,250.5", "₹50") into paise.
  /// Returns null for anything that is not a non-negative amount.
  static int? parsePaise(String input) {
    final cleaned = input.replaceAll(RegExp(r'[₹,\s]'), '');
    if (!RegExp(r'^\d+(\.\d{0,2})?$').hasMatch(cleaned)) return null;
    final parts = cleaned.split('.');
    final rupees = int.parse(parts[0]);
    final paise = parts.length == 2 ? int.parse(parts[1].padRight(2, '0')) : 0;
    return rupees * 100 + paise;
  }

  /// `125000` -> `1,250.00` using the Indian digit grouping (12,34,567.00).
  static String format(int paise) {
    final negative = paise < 0;
    final abs = paise.abs();
    final rupees = _group(abs ~/ 100);
    final p = (abs % 100).toString().padLeft(2, '0');
    return '${negative ? '-' : ''}$rupees.$p';
  }

  /// Same as [format] with the rupee sign in front.
  static String formatRupees(int paise) => '₹${format(paise)}';

  static String _group(int rupees) {
    final s = rupees.toString();
    if (s.length <= 3) return s;
    final head = s.substring(0, s.length - 3);
    final tail = s.substring(s.length - 3);
    final buffer = StringBuffer();
    for (var i = 0; i < head.length; i++) {
      if (i > 0 && (head.length - i).isEven) buffer.write(',');
      buffer.write(head[i]);
    }
    return '$buffer,$tail';
  }
}
