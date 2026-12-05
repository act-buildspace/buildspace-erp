import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../../application/billing_documents.dart';
import '../../domain/bill.dart';
import '../../domain/bill_archive_path.dart';
import 'bill_actions.dart';
import 'bill_widgets.dart';

/// Admin tools for an issued bill's PDF: print or save it, and save the
/// archive copy again when the first attempt failed.
class BillPdfCard extends ConsumerWidget {
  const BillPdfCard({super.key, required this.bill});

  final Bill bill;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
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
        final saved = await docs.archive(bill);
        return 'PDF saved to ${saved.path}';
      } catch (e) {
        return archiveFailureMessage(e);
      }
    }

    return BillSection(
      title: 'PDF copy',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                bill.localArchived
                    ? Icons.check_circle_outline
                    : Icons.error_outline,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  bill.localArchived
                      ? 'Saved on this computer in Documents, bills, year, month.'
                      : 'Not saved yet.',
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('Google Drive copy: not connected yet.', style: muted),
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
            ],
          ),
        ],
      ),
    );
  }
}
