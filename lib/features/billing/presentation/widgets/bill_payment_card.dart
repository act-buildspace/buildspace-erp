import 'package:flutter/material.dart';

import '../../domain/bill.dart';
import 'bill_widgets.dart';

/// The "payment received" switch an admin uses on an issued bill.
class BillPaymentCard extends StatelessWidget {
  const BillPaymentCard({
    super.key,
    required this.bill,
    required this.onChanged,
  });

  final Bill bill;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Card(
    child: SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      title: const Text('Payment received'),
      subtitle: Text(
        bill.isPaid
            ? 'Marked paid${bill.paidAt != null ? ' on ${formatDate(bill.paidAt)}' : ''}'
            : 'Not paid yet',
      ),
      value: bill.isPaid,
      onChanged: onChanged,
    ),
  );
}
