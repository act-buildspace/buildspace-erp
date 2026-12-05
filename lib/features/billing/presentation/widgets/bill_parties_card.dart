import 'package:flutter/material.dart';

import '../../domain/bill.dart';
import 'bill_widgets.dart';

/// Who the bill is to and where it is delivered, side by side on a wide
/// screen and stacked on a narrow one.
class BillPartiesCard extends StatelessWidget {
  const BillPartiesCard({super.key, required this.bill});

  final Bill bill;

  @override
  Widget build(BuildContext context) => BillSection(
    title: 'Parties',
    child: LayoutBuilder(
      builder: (context, c) {
        final billTo = _PartyBlock(label: 'Bill to', party: bill.billTo);
        final deliveredTo = _PartyBlock(
          label: 'Delivered to',
          party: bill.deliveredTo,
        );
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

class _PartyBlock extends StatelessWidget {
  const _PartyBlock({required this.label, required this.party});

  final String label;
  final BillParty party;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          party.name.isEmpty ? '—' : party.name,
          style: theme.textTheme.titleSmall,
        ),
        if (party.address.isNotEmpty) Text(party.address),
        if (party.contact.isNotEmpty) Text(party.contact),
      ],
    );
  }
}
