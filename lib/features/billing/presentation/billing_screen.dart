import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/async_states.dart';
import '../../../shared/widgets/page_scaffold.dart';
import '../application/billing_providers.dart';
import '../domain/bill.dart';
import '../domain/money.dart';
import 'bill_widgets.dart';

enum _Filter {
  all('All'),
  drafts('Drafts'),
  unpaid('Unpaid'),
  paid('Paid');

  const _Filter(this.label);
  final String label;

  bool matches(Bill b) => switch (this) {
    _Filter.all => true,
    _Filter.drafts => b.isDraft,
    _Filter.unpaid => b.isUnpaid,
    _Filter.paid => b.isIssued && b.isPaid,
  };
}

class BillingScreen extends ConsumerStatefulWidget {
  const BillingScreen({super.key});

  @override
  ConsumerState<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends ConsumerState<BillingScreen> {
  var _filter = _Filter.all;

  @override
  Widget build(BuildContext context) {
    final bills = ref.watch(billsProvider);
    final perms = ref.watch(billingPermissionsProvider);
    final unpaid = ref.watch(unpaidBillTotalProvider);

    return PageScaffold(
      title: 'Billing',
      subtitle: unpaid != null && unpaid > 0
          ? '${Money.formatRupees(unpaid)} unpaid'
          : 'Bills for services the club sells',
      actions: [
        if (perms.canIssue)
          MediaQuery.sizeOf(context).width < 600
              ? IconButton.outlined(
                  tooltip: 'Bill settings',
                  onPressed: () => context.go('/billing/settings'),
                  icon: const Icon(Icons.tune),
                )
              : OutlinedButton.icon(
                  onPressed: () => context.go('/billing/settings'),
                  icon: const Icon(Icons.tune),
                  label: const Text('Bill settings'),
                ),
        FilledButton.icon(
          onPressed: () => context.go('/billing/new'),
          icon: const Icon(Icons.add),
          label: Text(perms.canIssue ? 'New bill' : 'Draft a bill'),
        ),
      ],
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final f in _Filter.values)
              ChoiceChip(
                label: Text(f.label),
                selected: _filter == f,
                onSelected: (_) => setState(() => _filter = f),
              ),
          ],
        ),
        const SizedBox(height: 16),
        bills.when(
          loading: () => const SkeletonList(),
          error: (_, _) => ErrorRetry(
            message: 'Could not load bills. Check your connection.',
            onRetry: () => ref.invalidate(billsProvider),
          ),
          data: (all) {
            final shown = all.where(_filter.matches).toList();
            if (shown.isEmpty) {
              return EmptyNote(_emptyMessage(all.isEmpty, perms.canIssue));
            }
            return Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < shown.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    _BillRow(bill: shown[i]),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  String _emptyMessage(bool noBillsAtAll, bool isAdmin) {
    if (noBillsAtAll) {
      return isAdmin
          ? 'No bills yet. Start a draft, then issue it when it is ready.'
          : 'No bills yet. Draft one and an admin will issue it.';
    }
    return switch (_filter) {
      _Filter.drafts => 'No drafts waiting.',
      _Filter.unpaid => 'Nothing unpaid.',
      _Filter.paid => 'No paid bills yet.',
      _Filter.all => 'No bills yet.',
    };
  }
}

class _BillRow extends StatelessWidget {
  const _BillRow({required this.bill});
  final Bill bill;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final when = bill.isIssued ? bill.issuedAt : bill.createdAt;
    final detail = [
      bill.service.label,
      if (bill.number != null) 'No. ${bill.number}',
      if (when != null) formatDate(when),
    ].join('  ·  ');
    return InkWell(
      onTap: () => context.go('/billing/${bill.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    bill.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Money.formatRupees(bill.totalPaise),
                  style: tabular(theme.textTheme.titleSmall),
                ),
                const SizedBox(height: 4),
                BillStatusChip(bill),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
