import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../domain/bill.dart';
import '../domain/contact_check.dart';
import '../domain/money.dart';
import 'bill_editor_fields.dart';
import 'bill_widgets.dart';

class PartyForm extends StatelessWidget {
  const PartyForm({
    super.key,
    required this.fields,
    required this.showErrors,
    required this.onChanged,
  });
  final PartyFields fields;
  final bool showErrors;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TextField(
        controller: fields.name,
        textCapitalization: TextCapitalization.words,
        onChanged: (_) => onChanged(),
        decoration: InputDecoration(
          labelText: 'Name or institution *',
          errorText: requiredError(
            fields.name,
            showErrors,
            'Enter who the bill is for.',
          ),
        ),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: fields.address,
        textCapitalization: TextCapitalization.words,
        minLines: 1,
        maxLines: 3,
        onChanged: (_) => onChanged(),
        decoration: InputDecoration(
          labelText: 'Address *',
          errorText: requiredError(
            fields.address,
            showErrors,
            'Enter the address.',
          ),
        ),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: fields.contact,
        keyboardType: TextInputType.emailAddress,
        autocorrect: false,
        onChanged: (_) => onChanged(),
        decoration: InputDecoration(
          labelText: 'Phone or email *',
          hintText: '98765 43210 or name@example.com',
          errorText: showErrors
              ? ContactCheck.problem(fields.contact.text)
              : null,
        ),
      ),
    ],
  );
}

/// An item: its service picker, then the inputs that service needs.
class ItemEditor extends StatelessWidget {
  const ItemEditor({
    super.key,
    required this.index,
    required this.item,
    required this.showErrors,
    required this.onChanged,
    required this.onRemove,
  });
  final int index;
  final EditorItem item;
  final bool showErrors;
  final VoidCallback onChanged;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<ServiceKind>(
                initialValue: item.kind,
                decoration: InputDecoration(labelText: 'Item ${index + 1} is'),
                items: [
                  for (final k in itemKinds)
                    DropdownMenuItem(value: k, child: Text(k.label)),
                ],
                onChanged: (k) {
                  if (k == null) return;
                  item.changeKind(k);
                  onChanged();
                },
              ),
            ),
            if (onRemove != null)
              IconButton(
                tooltip: 'Remove item ${index + 1}',
                onPressed: onRemove,
                icon: const Icon(Icons.delete_outline),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (item.isJob)
          JobEditor(item: item, showErrors: showErrors, onChanged: onChanged)
        else
          LineEditor(
            index: index,
            fields: item.line,
            showErrors: showErrors,
            onChanged: onChanged,
          ),
      ],
    );
  }
}

class JobEditor extends StatelessWidget {
  const JobEditor({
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
    Widget field(
      TextEditingController c,
      String label, {
      String? prefix,
      String? helper,
      String? fix,
      bool whole = false,
    }) => TextField(
      controller: c,
      keyboardType: TextInputType.numberWithOptions(decimal: !whole),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(whole ? r'[0-9]' : r'[0-9.]')),
      ],
      onChanged: (_) => onChanged(),
      decoration: InputDecoration(
        labelText: fix == null ? label : '$label *',
        prefixText: prefix,
        helperText: helper,
        helperMaxLines: 2,
        errorText: fix == null ? null : requiredError(c, showErrors, fix),
      ),
    );
    Widget timePart(
      TextEditingController c,
      String label, {
      bool upTo59 = false,
    }) {
      final over = upTo59 && (int.tryParse(c.text.trim()) ?? 0) > 59;
      return TextField(
        controller: c,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: (_) => onChanged(),
        decoration: InputDecoration(
          labelText: '$label *',
          errorMaxLines: 2,
          errorText: over
              ? 'Use 0 to 59.'
              : requiredError(c, showErrors, 'Enter 0 if none.'),
        ),
      );
    }

    final job = f.toJob(item.kind);
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, c) {
        final columns = c.maxWidth >= 640 ? 3 : 1;
        final w = (c.maxWidth - 12 * (columns - 1)) / columns;
        Widget cell(Widget child) => SizedBox(width: w, child: child);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: f.title,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => onChanged(),
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                helperText: 'What is being made, e.g. Chassis bracket.',
              ),
            ),
            const SizedBox(height: 16),
            Text('Duration per item', style: theme.textTheme.titleSmall),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: timePart(f.hrs, 'Hours')),
                const SizedBox(width: 12),
                Expanded(child: timePart(f.mins, 'Minutes', upTo59: true)),
                if (!printing) ...[
                  const SizedBox(width: 12),
                  Expanded(child: timePart(f.secs, 'Seconds', upTo59: true)),
                ],
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                cell(
                  field(
                    f.items,
                    'Number of items',
                    whole: true,
                    fix: 'Enter how many items.',
                  ),
                ),
                cell(
                  field(
                    f.hourRate,
                    'Rate per hour',
                    prefix: '₹ ',
                    fix: 'Enter the rate per hour.',
                  ),
                ),
                if (printing) ...[
                  cell(
                    field(
                      f.grams,
                      'Weight per item (grams)',
                      fix: 'Enter the weight in grams.',
                    ),
                  ),
                  cell(
                    field(
                      f.gramRate,
                      'Rate per gram',
                      prefix: '₹ ',
                      fix: 'Enter the rate per gram.',
                    ),
                  ),
                ] else
                  cell(
                    field(
                      f.itemCost,
                      'Cost of each item',
                      prefix: '₹ ',
                      fix: 'Enter the cost of each item.',
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Text('Discount (optional)', style: theme.textTheme.titleSmall),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                cell(
                  field(f.discount, 'Discount on the whole job', prefix: '₹ '),
                ),
                cell(
                  field(
                    f.rateAfter,
                    'Rate per item after discount',
                    prefix: '₹ ',
                    helper: 'Fill this to set the rate yourself.',
                  ),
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
      },
    );
  }
}

/// Inputs for a counted item or a single-amount item.
class LineEditor extends StatelessWidget {
  const LineEditor({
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final amount = fields.toLine(ServiceKind.other).amountPaise;
    final number = FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'));

    final description = TextField(
      controller: fields.description,
      textCapitalization: TextCapitalization.sentences,
      onChanged: (_) => onChanged(),
      decoration: InputDecoration(
        labelText: 'Item ${index + 1} description *',
        errorText: requiredError(
          fields.description,
          showErrors,
          'Describe what is being billed.',
        ),
      ),
    );
    final fixedToggle = CheckboxListTile(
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

    if (fields.fixed) {
      final amountField = TextField(
        controller: fields.rate,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [number],
        onChanged: (_) => onChanged(),
        decoration: InputDecoration(
          labelText: 'Amount *',
          prefixText: '₹ ',
          errorText: requiredError(
            fields.rate,
            showErrors,
            'Enter the amount.',
          ),
        ),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, c) => c.maxWidth >= 640
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 6, child: description),
                      const SizedBox(width: 12),
                      Expanded(flex: 2, child: amountField),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      description,
                      const SizedBox(height: 12),
                      amountField,
                    ],
                  ),
          ),
          fixedToggle,
        ],
      );
    }

    final quantity = TextField(
      controller: fields.quantity,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
      onChanged: (_) => onChanged(),
      decoration: InputDecoration(
        labelText: 'Quantity *',
        errorText:
            showErrors && (double.tryParse(fields.quantity.text) ?? 0) <= 0
            ? 'Enter a quantity above 0.'
            : null,
      ),
    );
    final unit = TextField(
      controller: fields.unit,
      onChanged: (_) => onChanged(),
      decoration: InputDecoration(
        labelText: 'Unit *',
        errorText: requiredError(fields.unit, showErrors, 'Enter a unit.'),
      ),
    );
    final rate = TextField(
      controller: fields.rate,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [number],
      onChanged: (_) => onChanged(),
      decoration: InputDecoration(
        labelText: 'Rate *',
        prefixText: '₹ ',
        errorText: requiredError(fields.rate, showErrors, 'Enter the rate.'),
      ),
    );
    final amountText = Text(
      Money.formatRupees(amount),
      style: tabular(theme.textTheme.titleSmall),
    );

    final layout = LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth >= 640) {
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
                child: Align(
                  alignment: Alignment.centerRight,
                  child: amountText,
                ),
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
                amountText,
              ],
            ),
          ],
        );
      },
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [layout, fixedToggle],
    );
  }
}
