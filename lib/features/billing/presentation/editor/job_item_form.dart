import 'package:flutter/material.dart';

import '../../../../shared/widgets/field_grid.dart';
import '../../../../shared/widgets/form_fields.dart';
import '../../domain/bill.dart';
import '../../domain/money.dart';
import 'duration_fields.dart';
import 'editor_fields.dart';

/// Inputs for a 3D print or a laser engraving, which are billed as one entry:
/// how long each item takes, what it costs and an optional discount.
class JobItemForm extends StatelessWidget {
  const JobItemForm({
    super.key,
    required this.item,
    required this.showErrors,
    required this.onChanged,
  });

  final EditorItem item;
  final bool showErrors;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final printing = item.kind == ServiceKind.printing3d;
    final f = item.job;
    final theme = Theme.of(context);
    final job = f.toJob(item.kind);

    String? missing(TextEditingController c, String fix) =>
        requiredError(c, showErrors, fix);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FormTextField(
          controller: f.title,
          label: 'Description (optional)',
          helperText: 'What is being made, e.g. Chassis bracket.',
          textCapitalization: TextCapitalization.sentences,
          onChanged: onChanged,
        ),
        const SizedBox(height: 16),
        Text('Duration per item', style: theme.textTheme.titleSmall),
        const SizedBox(height: 12),
        DurationFields(
          hours: f.hrs,
          minutes: f.mins,
          seconds: printing ? null : f.secs,
          showErrors: showErrors,
          onChanged: onChanged,
        ),
        const SizedBox(height: 16),
        FieldGrid(
          children: [
            FormTextField.whole(
              controller: f.items,
              label: 'Number of items',
              required: true,
              onChanged: onChanged,
              errorText: missing(f.items, 'Enter how many items.'),
            ),
            FormTextField.rupees(
              controller: f.hourRate,
              label: 'Rate per hour',
              required: true,
              onChanged: onChanged,
              errorText: missing(f.hourRate, 'Enter the rate per hour.'),
            ),
            if (printing) ...[
              FormTextField.decimal(
                controller: f.grams,
                label: 'Weight per item (grams)',
                required: true,
                onChanged: onChanged,
                errorText: missing(f.grams, 'Enter the weight in grams.'),
              ),
              FormTextField.rupees(
                controller: f.gramRate,
                label: 'Rate per gram',
                required: true,
                onChanged: onChanged,
                errorText: missing(f.gramRate, 'Enter the rate per gram.'),
              ),
            ] else
              FormTextField.rupees(
                controller: f.itemCost,
                label: 'Cost of each item',
                required: true,
                onChanged: onChanged,
                errorText: missing(f.itemCost, 'Enter the cost of each item.'),
              ),
          ],
        ),
        const SizedBox(height: 20),
        Text('Discount (optional)', style: theme.textTheme.titleSmall),
        const SizedBox(height: 12),
        FieldGrid(
          children: [
            FormTextField.rupees(
              controller: f.discount,
              label: 'Discount on the whole job',
              onChanged: onChanged,
            ),
            FormTextField.rupees(
              controller: f.rateAfter,
              label: 'Rate per item after discount',
              helperText: 'Fill this to set the rate yourself.',
              onChanged: onChanged,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          job.hasInput
              ? '${job.items} ${job.items == 1 ? 'item' : 'items'} at '
                    '${Money.formatRupees(job.ratePaise)} each, billed as one entry.'
              : 'Enter the duration and the ${printing ? 'weight' : 'item cost'} to see the rate.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
