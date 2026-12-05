import 'package:flutter/material.dart';

import '../../domain/bill.dart';
import '../../domain/drive_status.dart';

/// One line about one copy of the PDF: an icon and a sentence, so the state
/// never rests on colour alone.
class CopyStatusRow extends StatelessWidget {
  const CopyStatusRow({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  /// The copy kept on this device.
  factory CopyStatusRow.local(Bill bill) => CopyStatusRow(
    icon: bill.localArchived ? Icons.check_circle_outline : Icons.error_outline,
    text: bill.localArchived
        ? 'Saved on this computer in Documents, bills, year, month.'
        : 'Not saved on this computer yet.',
  );

  /// The copy in Google Drive.
  factory CopyStatusRow.drive(Bill bill) => switch (bill.drive) {
    DriveStatus.uploaded => const CopyStatusRow(
      icon: Icons.cloud_done_outlined,
      text: 'Saved in Google Drive in Bills, year, month.',
    ),
    DriveStatus.failed => const CopyStatusRow(
      icon: Icons.cloud_off_outlined,
      text: 'Not uploaded to Google Drive. Try again.',
    ),
    DriveStatus.pending => const CopyStatusRow(
      icon: Icons.cloud_upload_outlined,
      text: 'Waiting to upload to Google Drive.',
    ),
  };

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    );
  }
}
