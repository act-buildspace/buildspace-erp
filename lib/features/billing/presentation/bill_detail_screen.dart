import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/page_scaffold.dart';
import '../application/billing_documents.dart';
import '../application/billing_providers.dart';
import '../domain/bill.dart';
import 'widgets/bill_actions.dart';
import 'widgets/bill_line_row.dart';
import 'widgets/bill_parties_card.dart';
import 'widgets/bill_payment_card.dart';
import 'widgets/bill_pdf_card.dart';
import 'widgets/bill_widgets.dart';

class BillDetailScreen extends ConsumerWidget {
  const BillDetailScreen({super.key, required this.billId});
  final String billId;

  /// Issues [bill] after the admin confirms, then saves its PDF copy.
  Future<void> _issue(BuildContext context, WidgetRef ref, Bill bill) async {
    if (bill.problems.isNotEmpty) {
      return runBillAction(context, () async => bill.problems.first);
    }
    final settings = ref.read(billingSettingsProvider).value;
    final incomplete = settings != null && !settings.isComplete;
    final ok = await confirmDialog(
      context,
      title: 'Issue this bill to ${bill.title}?',
      body:
          'It gets the next bill number for today and is locked. '
          'You cannot edit it afterwards.'
          '${incomplete ? '\n\nBill settings are incomplete, so the signatory, bank details or UPI ID will be missing from the PDF.' : ''}',
      confirmLabel: 'Issue bill',
    );
    if (!ok || !context.mounted) return;
    await runBillAction(context, () async {
      final issued = await ref.read(billRepositoryProvider).issue(bill.id);
      try {
        final saved = await ref.read(billDocumentsProvider).archive(issued);
        final retry = saved.complete
            ? ''
            : ' Use the PDF copy card to try again.';
        return 'Issued as bill ${issued.number}. ${saved.summary}$retry';
      } catch (e) {
        return 'Issued as bill ${issued.number}. '
            '${archiveFailureMessage(e)} Use the PDF copy card to try again.';
      }
    });
  }

  Future<void> _deleteDraft(
    BuildContext context,
    WidgetRef ref,
    Bill bill,
  ) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete this draft?',
      body: 'The draft for ${bill.title} is removed for good.',
      confirmLabel: 'Delete draft',
    );
    if (!ok || !context.mounted) return;
    await runBillAction(context, () async {
      await ref.read(billRepositoryProvider).deleteDraft(bill.id);
      if (context.mounted) context.go('/billing');
      return 'Draft deleted';
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bills = ref.watch(billsProvider);
    final bill = ref.watch(billProvider(billId));
    final perms = ref.watch(billingPermissionsProvider);
    // Loaded ahead of Issue so the dialog can warn about missing details.
    if (perms.canIssue) ref.watch(billingSettingsProvider);

    if (bill == null) {
      return PageScaffold(
        title: 'Bill',
        children: [
          Text(
            bills.isLoading
                ? 'Loading the bill…'
                : 'This bill could not be found. It may have been deleted.',
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => context.go('/billing'),
            child: const Text('Back to billing'),
          ),
        ],
      );
    }

    final theme = Theme.of(context);
    return PageScaffold(
      title: bill.number != null ? 'Bill ${bill.number}' : 'Draft bill',
      subtitle: bill.title,
      actions: [
        TextButton.icon(
          onPressed: () => context.go('/billing'),
          icon: const Icon(Icons.arrow_back),
          label: const Text('All bills'),
        ),
        if (bill.isDraft)
          OutlinedButton(
            onPressed: () => context.go('/billing/${bill.id}/edit'),
            child: const Text('Edit'),
          ),
        if (bill.isDraft && perms.canIssue)
          FilledButton(
            onPressed: () => _issue(context, ref, bill),
            child: const Text('Issue bill'),
          ),
      ],
      children: [
        Row(
          children: [
            BillStatusChip(bill),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                [
                  if (bill.isIssued) 'Issued ${formatDate(bill.issuedAt)}',
                  if (bill.isDraft && bill.createdAt != null)
                    'Created ${formatDate(bill.createdAt)}',
                ].join('  ·  '),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        if (bill.isIssued && perms.canMarkPaid) ...[
          const SizedBox(height: 16),
          BillPaymentCard(
            bill: bill,
            onChanged: (paid) => runBillAction(context, () async {
              await ref
                  .read(billRepositoryProvider)
                  .setPaid(bill.id, paid: paid);
              return paid ? 'Marked as paid' : 'Marked as not paid';
            }),
          ),
        ],
        if (bill.isIssued && perms.canIssue) ...[
          const SizedBox(height: 16),
          BillPdfCard(bill: bill),
        ],
        const SizedBox(height: 16),
        BillPartiesCard(bill: bill),
        const SizedBox(height: 16),
        BillSection(
          title: 'Items',
          child: Column(
            children: [
              for (var i = 0; i < bill.lines.length; i++) ...[
                if (i > 0) const Divider(height: 20),
                BillLineRow(line: bill.lines[i]),
              ],
              const SizedBox(height: 16),
              BillTotals(bill: bill),
            ],
          ),
        ),
        if (bill.instructions.isNotEmpty) ...[
          const SizedBox(height: 16),
          BillSection(title: 'Instructions', child: Text(bill.instructions)),
        ],
        if (bill.isDraft) ...[
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _deleteDraft(context, ref, bill),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Delete draft'),
            ),
          ),
        ],
      ],
    );
  }
}
