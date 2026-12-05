import 'package:flutter/material.dart';

import '../../domain/bill.dart';

/// Which bills the Billing list shows.
enum BillFilter {
  all('All'),
  drafts('Drafts'),
  unpaid('Unpaid'),
  paid('Paid');

  const BillFilter(this.label);
  final String label;

  bool matches(Bill b) => switch (this) {
    BillFilter.all => true,
    BillFilter.drafts => b.isDraft,
    BillFilter.unpaid => b.isUnpaid,
    BillFilter.paid => b.isIssued && b.isPaid,
  };

  /// What the list says when nothing matches this filter.
  String get emptyMessage => switch (this) {
    BillFilter.all => 'No bills yet.',
    BillFilter.drafts => 'No drafts waiting.',
    BillFilter.unpaid => 'Nothing unpaid.',
    BillFilter.paid => 'No paid bills yet.',
  };
}

/// One chip per [BillFilter].
class BillFilterBar extends StatelessWidget {
  const BillFilterBar({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final BillFilter selected;
  final ValueChanged<BillFilter> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final f in BillFilter.values)
        ChoiceChip(
          label: Text(f.label),
          selected: selected == f,
          onSelected: (_) => onSelected(f),
        ),
    ],
  );
}
