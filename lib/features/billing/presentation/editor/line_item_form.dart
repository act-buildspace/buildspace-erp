import 'package:flutter/material.dart';

import '../../../../shared/widgets/form_fields.dart';
import '../../domain/bill.dart';
import '../../domain/money.dart';
import '../widgets/bill_widgets.dart';
import 'editor_fields.dart';

/// Inputs for a counted item (description, quantity, unit, rate) or, when
/// "no quantity" is ticked, a single amount.
class LineItemForm extends StatelessWidget {
  const LineItemForm({
    super.key,
    required this.index,
    required this.fields,
    required this.showErrors,
    required this.onChanged,
  });

  final int index;
  final LineFields fields;
  final bool showErrors;
  final VoidCallback onChanged;

  /// Wide enough to put the fields on one row.
  static const _wide = 640.0;

  @override
  Widget build(BuildContext context) {
    final description = FormTextField(
      controller: fields.description,
      label: 'Item ${index + 1} description',
      required: true,
      textCapitalization: TextCapitalization.sentences,
      onChanged: onChanged,
      errorText: requiredError(
        fields.description,
        showErrors,
        'Describe what is being billed.',
      ),
    );
    final toggle = CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      controlAffinity: ListTileControlAffinity.leading,
      value: fields.fixed,
      onChanged: (v) {
        fields.fixed = v ?? false;
        onChanged();
      },
      title: const Text('No quantity, just one amount'),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        fields.fixed
            ? _fixedAmount(description)
            : _counted(context, description),
        toggle,
      ],
    );
  }

  Widget _fixedAmount(Widget description) {
    final amount = FormTextField.rupees(
      controller: fields.rate,
      label: 'Amount',
      required: true,
      onChanged: onChanged,
      errorText: requiredError(fields.rate, showErrors, 'Enter the amount.'),
    );
    return LayoutBuilder(
      builder: (context, c) => c.maxWidth >= _wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 6, child: description),
                const SizedBox(width: 12),
                Expanded(flex: 2, child: amount),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [description, const SizedBox(height: 12), amount],
            ),
    );
  }

  Widget _counted(BuildContext context, Widget description) {
    final theme = Theme.of(context);
    final quantity = FormTextField.decimal(
      controller: fields.quantity,
      label: 'Quantity',
      required: true,
      onChanged: onChanged,
      errorText: showErrors && (double.tryParse(fields.quantity.text) ?? 0) <= 0
          ? 'Enter a quantity above 0.'
          : null,
    );
    final unit = FormTextField(
      controller: fields.unit,
      label: 'Unit',
      required: true,
      onChanged: onChanged,
      errorText: requiredError(fields.unit, showErrors, 'Enter a unit.'),
    );
    final rate = FormTextField.rupees(
      controller: fields.rate,
      label: 'Rate',
      required: true,
      onChanged: onChanged,
      errorText: requiredError(fields.rate, showErrors, 'Enter the rate.'),
    );
    final amount = Text(
      Money.formatRupees(fields.toLine(ServiceKind.other).amountPaise),
      style: tabular(theme.textTheme.titleSmall),
    );
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth >= _wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 5, child: description),
              const SizedBox(width: 12),
              Expanded(flex: 2, child: quantity),
              const SizedBox(width: 12),
              Expanded(flex: 2, child: unit),
              const SizedBox(width: 12),
              Expanded(flex: 2, child: rate),
              const SizedBox(width: 12),
              SizedBox(
                width: 110,
                height: 48,
                child: Align(alignment: Alignment.centerRight, child: amount),
              ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            description,
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: quantity),
                const SizedBox(width: 12),
                Expanded(child: unit),
              ],
            ),
            const SizedBox(height: 12),
            rate,
            const SizedBox(height: 8),
            Row(
              children: [
                Text('Amount', style: theme.textTheme.bodyMedium),
                const Spacer(),
                amount,
              ],
            ),
          ],
        );
      },
    );
  }
}
