import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../../application/billing_documents.dart';
import '../../domain/bill.dart';
import '../../domain/drive_client.dart';
import '../../domain/bill_archive_path.dart';
import '../../domain/drive_status.dart';
import 'bill_actions.dart';
import 'bill_widgets.dart';
import 'copy_status_row.dart';

/// Admin tools for an issued bill's PDF: print or save it, see where its
/// copies are, and save or upload a copy again when the first attempt failed.
class BillPdfCard extends ConsumerWidget {
  const BillPdfCard({super.key, required this.bill});

  final Bill bill;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docs = ref.read(billDocumentsProvider);

    Future<String?> printOrSave() async {
      final pdf = await docs.render(bill);
      await Printing.layoutPdf(
        name: BillArchivePath.fileNameFor(
          number: bill.number ?? bill.id,
          billedTo: bill.billTo.name,
        ),
        onLayout: (_) async => pdf,
      );
      return null;
    }

    Future<String?> saveCopy() async {
      try {
        final outcome = await docs.archive(bill);
        return outcome.summary;
      } catch (e) {
        return archiveFailureMessage(e);
      }
    }

    Future<String?> uploadToDrive() async {
      try {
        await docs.uploadToDrive(bill);
        return 'Uploaded to Google Drive.';
      } catch (e) {
        return e is DriveFailure
            ? e.message
            : 'The PDF could not be uploaded to Google Drive.';
      }
    }

    return BillSection(
      title: 'PDF copy',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CopyStatusRow.local(bill),
          const SizedBox(height: 8),
          CopyStatusRow.drive(bill),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () => runBillAction(context, printOrSave),
                icon: const Icon(Icons.print_outlined),
                label: const Text('Print or save PDF'),
              ),
              if (bill.archivePending)
                OutlinedButton.icon(
                  onPressed: () => runBillAction(context, saveCopy),
                  icon: const Icon(Icons.save_alt_outlined),
                  label: const Text('Save PDF copy'),
                ),
              if (bill.drivePending)
                OutlinedButton.icon(
                  onPressed: () => runBillAction(context, uploadToDrive),
                  icon: const Icon(Icons.cloud_upload_outlined),
                  label: Text(
                    bill.drive == DriveStatus.failed
                        ? 'Try Drive upload again'
                        : 'Upload to Google Drive',
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
