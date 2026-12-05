import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/async_states.dart';
import '../../../shared/widgets/page_scaffold.dart';
import '../application/billing_providers.dart';
import '../domain/money.dart';
import 'widgets/bill_filter.dart';
import 'widgets/bill_row.dart';

class BillingScreen extends ConsumerStatefulWidget {
  const BillingScreen({super.key});

  @override
  ConsumerState<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends ConsumerState<BillingScreen> {
  var _filter = BillFilter.unpaid;

  String _emptyMessage({required bool noBillsAtAll, required bool isAdmin}) {
    if (!noBillsAtAll) return _filter.emptyMessage;
    return isAdmin
        ? 'No bills yet. Start a draft, then issue it when it is ready.'
        : 'No bills yet. Draft one and an admin will issue it.';
  }

  @override
  Widget build(BuildContext context) {
    final bills = ref.watch(billsProvider);
    final perms = ref.watch(billingPermissionsProvider);
    final unpaid = ref.watch(unpaidBillTotalProvider);
    final narrow = MediaQuery.sizeOf(context).width < 600;

    return PageScaffold(
      title: 'Billing',
      subtitle: unpaid != null && unpaid > 0
          ? '${Money.formatRupees(unpaid)} unpaid'
          : 'Bills for services the club sells',
      actions: [
        if (perms.canIssue)
          narrow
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
        BillFilterBar(
          selected: _filter,
          onSelected: (f) => setState(() => _filter = f),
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
              return EmptyNote(
                _emptyMessage(
                  noBillsAtAll: all.isEmpty,
                  isAdmin: perms.canIssue,
                ),
              );
            }
            return Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < shown.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    BillRow(bill: shown[i]),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
