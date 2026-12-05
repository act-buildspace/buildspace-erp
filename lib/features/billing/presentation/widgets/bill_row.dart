import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../domain/bill.dart';
import '../../domain/money.dart';
import 'bill_widgets.dart';

/// One bill in the Billing list: who it is for, its number and date, the
/// total and its status.
class BillRow extends StatelessWidget {
  const BillRow({super.key, required this.bill});

  final Bill bill;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final when = bill.isIssued ? bill.issuedAt : bill.createdAt;
    final detail = [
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
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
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
