import 'package:flutter/material.dart';

import '../../domain/bill.dart';
import '../../domain/money.dart';
import 'bill_widgets.dart';

/// One item on a bill: what it is, how it was counted and its amount.
class BillLineRow extends StatelessWidget {
  const BillLineRow({super.key, required this.line});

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
              if (!line.fixedAmount) ...[
                const SizedBox(height: 2),
                Text(
                  '$qty ${line.unit} × ${Money.formatRupees(line.ratePaise)}',
                  style: tabular(
                    theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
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
