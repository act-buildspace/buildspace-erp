import 'bill.dart';

/// The numbered notes printed beside the signature. What the admin typed,
/// one note per line; when nothing was typed and the bill has 3D printing,
/// the standard notes from the bill template.
List<String> billInstructionLines(Bill bill) {
  final typed = [
    for (final line in bill.instructions.split('\n'))
      line.replaceFirst(RegExp(r'^\s*\d+[.)]\s*'), '').trim(),
  ].where((l) => l.isNotEmpty).toList();
  if (typed.isNotEmpty) return typed;
  final prints = bill.lines.any((l) => l.kind == ServiceKind.printing3d);
  return prints ? _printingNotes : const [];
}

const _printingNotes = [
  'Charges are based on actual material consumed and printing time.',
  'Design and modification charges are extra, if applicable.',
  'Minor surface variations are normal in 3D printing.',
];
