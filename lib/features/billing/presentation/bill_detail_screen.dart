import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';

import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/page_scaffold.dart';
import '../application/billing_documents.dart';
import '../application/billing_providers.dart';
import '../domain/bill.dart';
import '../domain/bill_archive_path.dart';
import '../domain/bill_repository.dart';
import '../domain/money.dart';
import 'bill_widgets.dart';

class BillDetailScreen extends ConsumerWidget {
  const BillDetailScreen({super.key, required this.billId});
  final String billId;

  Future<void> _run(
    BuildContext context,
    Future<String?> Function() action,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    String? message;
    try {
      message = await action();
    } on BillFailure catch (e) {
      message = e.message;
    }
    if (message != null) {
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bills = ref.watch(billsProvider);
    final bill = ref.watch(billProvider(billId));
    final perms = ref.watch(billingPermissionsProvider);
    final repo = ref.read(billRepositoryProvider);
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
    final muted = theme.colorScheme.onSurfaceVariant;
    final title = bill.number != null ? 'Bill ${bill.number}' : 'Draft bill';

    final actions = <Widget>[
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
          onPressed: () async {
            if (bill.problems.isNotEmpty) {
              return _run(context, () async => bill.problems.first);
            }
            final settings = ref.read(billingSettingsProvider).value;
            final ok = await confirmDialog(
              context,
              title: 'Issue this bill to ${bill.title}?',
              body:
                  'It gets the next bill number for today and is locked. '
                  'You cannot edit it afterwards.'
                  '${settings != null && !settings.isComplete ? '\n\nBill settings are incomplete, so the signatory, bank details or UPI ID will be missing from the PDF.' : ''}',
              confirmLabel: 'Issue bill',
            );
            if (!ok || !context.mounted) return;
            await _run(context, () async {
              final issued = await repo.issue(bill.id);
              try {
                final saved = await ref
                    .read(billDocumentsProvider)
                    .archive(issued);
                return 'Issued as bill ${issued.number}. PDF saved to ${saved.path}';
              } catch (e) {
                return 'Issued as bill ${issued.number}. '
                    '${archiveFailureMessage(e)} Use Save PDF copy to try again.';
              }
            });
          },
          child: const Text('Issue bill'),
        ),
    ];

    return PageScaffold(
      title: title,
      subtitle: bill.title,
      actions: actions,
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
                style: theme.textTheme.bodyMedium?.copyWith(color: muted),
              ),
            ),
          ],
        ),
        if (bill.isIssued && perms.canMarkPaid) ...[
          const SizedBox(height: 16),
          Card(
            child: SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 4,
              ),
              title: const Text('Payment received'),
              subtitle: Text(
                bill.isPaid
                    ? 'Marked paid${bill.paidAt != null ? ' on ${formatDate(bill.paidAt)}' : ''}'
                    : 'Not paid yet',
              ),
              value: bill.isPaid,
              onChanged: (paid) => _run(context, () async {
                await repo.setPaid(bill.id, paid: paid);
                return paid ? 'Marked as paid' : 'Marked as not paid';
              }),
            ),
          ),
        ],
        if (bill.isIssued && perms.canIssue) ...[
          const SizedBox(height: 16),
          _PdfCard(bill: bill, run: (a) => _run(context, a)),
        ],
        const SizedBox(height: 16),
        _Parties(bill: bill),
        const SizedBox(height: 16),
        BillSection(
          title: 'Items',
          child: Column(
            children: [
              for (var i = 0; i < bill.lines.length; i++) ...[
                if (i > 0) const Divider(height: 20),
                _LineRow(index: i + 1, line: bill.lines[i]),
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
              onPressed: () async {
                final ok = await confirmDialog(
                  context,
                  title: 'Delete this draft?',
                  body: 'The draft for ${bill.title} is removed for good.',
                  confirmLabel: 'Delete draft',
                );
                if (!ok || !context.mounted) return;
                await _run(context, () async {
                  await repo.deleteDraft(bill.id);
                  if (context.mounted) context.go('/billing');
                  return 'Draft deleted';
                });
              },
              icon: const Icon(Icons.delete_outline),
              label: const Text('Delete draft'),
            ),
          ),
        ],
      ],
    );
  }
}

class _Parties extends StatelessWidget {
  const _Parties({required this.bill});
  final Bill bill;

  @override
  Widget build(BuildContext context) {
    Widget party(String label, BillParty p) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          p.name.isEmpty ? '—' : p.name,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        if (p.address.isNotEmpty) Text(p.address),
        if (p.contact.isNotEmpty) Text(p.contact),
      ],
    );
    return BillSection(
      title: 'Parties',
      child: LayoutBuilder(
        builder: (context, c) {
          final billTo = party('Bill to', bill.billTo);
          final deliveredTo = party('Delivered to', bill.deliveredTo);
          if (c.maxWidth < 560) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [billTo, const SizedBox(height: 16), deliveredTo],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: billTo),
              const SizedBox(width: 24),
              Expanded(child: deliveredTo),
            ],
          );
        },
      ),
    );
  }
}

class _LineRow extends StatelessWidget {
  const _LineRow({required this.index, required this.line});
  final int index;
  final BillLine line;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final qty = line.quantity == line.quantity.roundToDouble()
        ? line.quantity.toInt().toString()
        : line.quantity.toString();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(line.description, style: theme.textTheme.bodyLarge),
              if (!line.fixedAmount) const SizedBox(height: 2),
              if (!line.fixedAmount)
                Text(
                  '$qty ${line.unit} × ${Money.formatRupees(line.ratePaise)}',
                  style: tabular(
                    theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          Money.formatRupees(line.amountPaise),
          style: tabular(theme.textTheme.titleSmall),
        ),
      ],
    );
  }
}

/// Admin tools for an issued bill's PDF: print or save it, and save the
/// archive copy again when the first attempt failed.
class _PdfCard extends ConsumerWidget {
  const _PdfCard({required this.bill, required this.run});
  final Bill bill;
  final Future<void> Function(Future<String?> Function()) run;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final docs = ref.read(billDocumentsProvider);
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
                onPressed: () => run(() async {
                  final pdf = await docs.render(bill);
                  await Printing.layoutPdf(
                    name: BillArchivePath.fileNameFor(
                      number: bill.number ?? bill.id,
                      billedTo: bill.billTo.name,
                    ),
                    onLayout: (_) async => pdf,
                  );
                  return null;
                }),
                icon: const Icon(Icons.print_outlined),
                label: const Text('Print or save PDF'),
              ),
              if (bill.archivePending)
                OutlinedButton.icon(
                  onPressed: () => run(() async {
                    try {
                      final saved = await docs.archive(bill);
                      return 'PDF saved to ${saved.path}';
                    } catch (e) {
                      return archiveFailureMessage(e);
                    }
                  }),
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
