const _ones = [
  '',
  'One',
  'Two',
  'Three',
  'Four',
  'Five',
  'Six',
  'Seven',
  'Eight',
  'Nine',
  'Ten',
  'Eleven',
  'Twelve',
  'Thirteen',
  'Fourteen',
  'Fifteen',
  'Sixteen',
  'Seventeen',
  'Eighteen',
  'Nineteen',
];

const _tens = [
  '',
  '',
  'Twenty',
  'Thirty',
  'Forty',
  'Fifty',
  'Sixty',
  'Seventy',
  'Eighty',
  'Ninety',
];

String _below100(int n) {
  if (n < 20) return _ones[n];
  final t = _tens[n ~/ 10];
  final o = _ones[n % 10];
  return o.isEmpty ? t : '$t $o';
}

String _below1000(int n) {
  final h = n ~/ 100;
  final rest = n % 100;
  final parts = <String>[
    if (h > 0) '${_ones[h]} Hundred',
    if (rest > 0) _below100(rest),
  ];
  return parts.join(' ');
}

/// Whole number in the Indian system: thousand, lakh, crore.
String numberInWords(int n) {
  if (n == 0) return 'Zero';
  final parts = <String>[];
  var rest = n;
  final crore = rest ~/ 10000000;
  rest %= 10000000;
  final lakh = rest ~/ 100000;
  rest %= 100000;
  final thousand = rest ~/ 1000;
  rest %= 1000;
  if (crore > 0) parts.add('${numberInWords(crore)} Crore');
  if (lakh > 0) parts.add('${_below100(lakh)} Lakh');
  if (thousand > 0) parts.add('${_below100(thousand)} Thousand');
  if (rest > 0) parts.add(_below1000(rest));
  return parts.join(' ');
}

/// `125050` paise -> `Rupees One Thousand Two Hundred Fifty and Paise Fifty Only`.
String amountInWords(int paise) {
  final rupees = paise ~/ 100;
  final p = paise % 100;
  final buffer = StringBuffer('Rupees ${numberInWords(rupees)}');
  if (p > 0) buffer.write(' and Paise ${numberInWords(p)}');
  buffer.write(' Only');
  return buffer.toString();
}
