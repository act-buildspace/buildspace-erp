import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../dashboard/home_panels.dart';
import '../application/billing_providers.dart';
import '../domain/bill.dart';
import '../domain/money.dart';
import 'widgets/bill_widgets.dart';

/// Admin Home: what is still owed, and the oldest unpaid bills to chase.
class HomeBillingPanel extends ConsumerWidget {
  const HomeBillingPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final bills = ref.watch(billsProvider).value;
    final issued = bills?.where((b) => b.isIssued).toList() ?? const <Bill>[];
    // Oldest first, so the longest-waiting payments come up top.
    final unpaid = issued.where((b) => !b.isPaid).toList()
      ..sort(
        (a, b) =>
            (a.issuedAt ?? DateTime(0)).compareTo(b.issuedAt ?? DateTime(0)),
      );
    final owed = ref.watch(unpaidBillTotalProvider) ?? 0;

    final Widget body;
    if (bills == null) {
      body = const PanelEmpty(
        icon: Icons.receipt_long_outlined,
        message: 'Loading bills',
      );
    } else if (issued.isEmpty) {
      body = const PanelEmpty(
        icon: Icons.receipt_long_outlined,
        message: 'No bills issued yet',
        hint: 'Unpaid bills and the amount outstanding appear here.',
      );
    } else if (unpaid.isEmpty) {
      body = const PanelEmpty(
        icon: Icons.check_circle_outline,
        message: 'Everything is paid',
        hint: 'Bills you issue appear here until they are marked paid.',
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            Money.formatRupees(owed),
            style: tabular(theme.textTheme.headlineMedium),
          ),
          Text(
            '${unpaid.length} unpaid ${unpaid.length == 1 ? 'bill' : 'bills'}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          for (final b in unpaid.take(3))
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => context.go('/billing/${b.id}'),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        b.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      Money.formatRupees(b.totalPaise),
                      style: tabular(theme.textTheme.bodyMedium),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    }

    return HomePanel(
      title: 'Billing',
      actionLabel: 'Open billing',
      actionPath: '/billing',
      child: body,
    );
  }
}
