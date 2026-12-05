import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/brand_colors.dart';
import '../../domain/amount_in_words.dart';
import '../../domain/bill.dart';
import '../../domain/money.dart';

final _date = DateFormat('d MMM y');
String formatDate(DateTime? d) => d == null ? '' : _date.format(d.toLocal());

/// Figures line up in columns when the digits have equal width.
TextStyle? tabular(TextStyle? style) =>
    style?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

/// Draft, Unpaid, Paid or Cancelled. Always icon plus word, never colour alone.
class BillStatusChip extends StatelessWidget {
  const BillStatusChip(this.bill, {super.key});
  final Bill bill;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final (label, icon, highlight) = switch (bill.status) {
      BillStatus.draft => ('Draft', Icons.edit_outlined, false),
      BillStatus.cancelled => ('Cancelled', Icons.block, false),
      BillStatus.issued =>
        bill.isPaid
            ? ('Paid', Icons.check_circle_outline, false)
            : ('Unpaid', Icons.schedule, true),
    };
    final background = highlight
        ? (dark
              ? BrandColors.amber.withValues(alpha: 0.16)
              : BrandColors.amberTint)
        : theme.colorScheme.surfaceContainerHighest;
    final foreground = highlight
        ? (dark ? BrandColors.amber : BrandColors.amberText)
        : theme.colorScheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(color: foreground),
          ),
        ],
      ),
    );
  }
}

/// Subtotal, round off, total and the amount in words.
class BillTotals extends StatelessWidget {
  const BillTotals({super.key, required this.bill});
  final Bill bill;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    Widget row(String label, String value, {TextStyle? style}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: style ?? theme.textTheme.bodyMedium),
          ),
          Text(value, style: tabular(style ?? theme.textTheme.bodyMedium)),
        ],
      ),
    );
    final round = bill.roundOffPaise;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        row('Subtotal', Money.formatRupees(bill.subtotalPaise)),
        if (round != 0)
          row(
            'Round off',
            '${round > 0 ? '+' : '-'}${Money.formatRupees(round.abs())}',
          ),
        const Divider(height: 20),
        row(
          'Total, inclusive of all taxes',
          Money.formatRupees(bill.totalPaise),
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        Text(
          amountInWords(bill.totalPaise),
          style: theme.textTheme.bodyMedium?.copyWith(color: muted),
        ),
      ],
    );
  }
}

/// A labelled block inside a screen. One border, no nested cards.
class BillSection extends StatelessWidget {
  const BillSection({super.key, required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    ),
  );
}
