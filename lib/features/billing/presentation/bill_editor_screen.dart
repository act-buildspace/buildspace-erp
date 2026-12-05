import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/page_scaffold.dart';
import '../application/billing_providers.dart';
import '../domain/bill.dart';
import '../domain/bill_repository.dart';
import '../domain/money.dart';
import '../domain/service_job.dart';
import 'bill_widgets.dart';

/// Services offered when adding an item. [ServiceKind.mixed] only describes a
/// whole bill, so it is not one of them.
final _itemKinds = [
  for (final k in ServiceKind.values)
    if (k != ServiceKind.mixed) k,
];

String _plain(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toString();

class _LineFields {
  _LineFields({
    String description = '',
    String qty = '',
    String unit = '',
    String rate = '',
    this.fixed = false,
  }) : description = TextEditingController(text: description),
       quantity = TextEditingController(text: qty),
       unit = TextEditingController(text: unit),
       rate = TextEditingController(text: rate);

  factory _LineFields.from(BillLine l) => _LineFields(
    description: l.description,
    qty: _plain(l.quantity),
    unit: l.unit,
    rate: Money.format(l.ratePaise),
    fixed: l.fixedAmount,
  );

  final TextEditingController description;
  final TextEditingController quantity;
  final TextEditingController unit;
  final TextEditingController rate;

  /// One amount, no quantity or unit.
  bool fixed;

  BillLine toLine(ServiceKind kind) => fixed
      ? BillLine.fixed(
          description: description.text.trim(),
          amountPaise: Money.parsePaise(rate.text) ?? 0,
          kind: kind,
        )
      : BillLine(
          description: description.text.trim(),
          quantity: double.tryParse(quantity.text.trim()) ?? 0,
          unit: unit.text.trim(),
          ratePaise: Money.parsePaise(rate.text) ?? 0,
          kind: kind,
        );

  void dispose() {
    description.dispose();
    quantity.dispose();
    unit.dispose();
    rate.dispose();
  }
}

/// Inputs for a 3D printing or laser engraving item.
class _JobFields {
  _JobFields([ServiceJob? j])
    : title = TextEditingController(text: j?.title ?? ''),
      items = TextEditingController(text: '${j?.items ?? 1}'),
      hours = TextEditingController(
        text: j != null && j.hours > 0 ? _plain(j.hours) : '',
      ),
      hourRate = TextEditingController(
        text: Money.format(j?.hourRatePaise ?? ServiceJob.defaultHourRatePaise),
      ),
      grams = TextEditingController(
        text: j != null && j.grams > 0 ? _plain(j.grams) : '',
      ),
      gramRate = TextEditingController(
        text: Money.format(j?.gramRatePaise ?? ServiceJob.defaultGramRatePaise),
      ),
      itemCost = TextEditingController(
        text: j != null && j.itemCostPaise > 0
            ? Money.format(j.itemCostPaise)
            : '',
      ),
      discount = TextEditingController(
        text: j != null && j.discountPaise > 0
            ? Money.format(j.discountPaise)
            : '',
      ),
      rateAfter = TextEditingController(
        text: j?.rateAfterDiscountPaise == null
            ? ''
            : Money.format(j!.rateAfterDiscountPaise!),
      );

  final TextEditingController title;
  final TextEditingController items;
  final TextEditingController hours;
  final TextEditingController hourRate;
  final TextEditingController grams;
  final TextEditingController gramRate;
  final TextEditingController itemCost;
  final TextEditingController discount;
  final TextEditingController rateAfter;

  ServiceJob toJob(ServiceKind kind) => ServiceJob(
    kind: kind,
    title: title.text.trim(),
    items: int.tryParse(items.text.trim()) ?? 0,
    hours: double.tryParse(hours.text.trim()) ?? 0,
    hourRatePaise: Money.parsePaise(hourRate.text) ?? 0,
    grams: double.tryParse(grams.text.trim()) ?? 0,
    gramRatePaise: Money.parsePaise(gramRate.text) ?? 0,
    itemCostPaise: Money.parsePaise(itemCost.text) ?? 0,
    discountPaise: Money.parsePaise(discount.text) ?? 0,
    rateAfterDiscountPaise: rateAfter.text.trim().isEmpty
        ? null
        : Money.parsePaise(rateAfter.text),
  );

  void dispose() {
    for (final c in [
      title,
      items,
      hours,
      hourRate,
      grams,
      gramRate,
      itemCost,
      discount,
      rateAfter,
    ]) {
      c.dispose();
    }
  }
}

/// One thing on the bill. Its service decides which inputs it shows, so a
/// single bill can carry a print, an engraving and some guidance.
class _Item {
  _Item(this.kind, {_LineFields? line, _JobFields? job})
    : line =
          line ??
          _LineFields(unit: kind.defaultUnit, fixed: kind.usuallyFixedAmount),
      job = job ?? _JobFields();

  factory _Item.from(BillLine l) {
    final kind = l.kind ?? ServiceKind.other;
    return _Item(
      kind,
      line: _LineFields.from(l),
      job: l.job == null ? null : _JobFields(l.job),
    );
  }

  ServiceKind kind;
  final _LineFields line;
  final _JobFields job;

  bool get isJob => ServiceJob.supports(kind);

  BillLine toLine() => isJob ? job.toJob(kind).toLine() : line.toLine(kind);

  /// Changing the service keeps what was typed, and lets an untouched line
  /// follow the new service's habits.
  void changeKind(ServiceKind next) {
    final untouched = line.description.text.isEmpty && line.rate.text.isEmpty;
    if (line.unit.text.trim().isEmpty || line.unit.text == kind.defaultUnit) {
      line.unit.text = next.defaultUnit;
    }
    if (untouched) line.fixed = next.usuallyFixedAmount;
    kind = next;
  }

  void dispose() {
    line.dispose();
    job.dispose();
  }
}

class _PartyFields {
  _PartyFields([BillParty? p])
    : name = TextEditingController(text: p?.name ?? ''),
      address = TextEditingController(text: p?.address ?? ''),
      contact = TextEditingController(text: p?.contact ?? '');
  final TextEditingController name;
  final TextEditingController address;
  final TextEditingController contact;

  BillParty toParty() => BillParty(
    name: name.text.trim(),
    address: address.text.trim(),
    contact: contact.text.trim(),
  );

  void dispose() {
    name.dispose();
    address.dispose();
    contact.dispose();
  }
}

/// Create or edit a draft bill. Anyone who may draft bills can use it; only an
/// admin issues the result.
class BillEditorScreen extends ConsumerStatefulWidget {
  const BillEditorScreen({super.key, this.billId});

  /// Null when creating a new draft.
  final String? billId;

  @override
  ConsumerState<BillEditorScreen> createState() => _BillEditorScreenState();
}

class _BillEditorScreenState extends ConsumerState<BillEditorScreen> {
  final _billTo = _PartyFields();
  final _deliveredTo = _PartyFields();
  final _instructions = TextEditingController();
  final _items = <_Item>[];
  var _sameAsBillTo = true;
  var _loaded = false;
  var _saving = false;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    if (widget.billId == null) _items.add(_Item(ServiceKind.printing3d));
  }

  @override
  void dispose() {
    _billTo.dispose();
    _deliveredTo.dispose();
    _instructions.dispose();
    for (final i in _items) {
      i.dispose();
    }
    super.dispose();
  }

  void _load(Bill bill) {
    _loaded = true;
    _billTo.name.text = bill.billTo.name;
    _billTo.address.text = bill.billTo.address;
    _billTo.contact.text = bill.billTo.contact;
    _sameAsBillTo =
        bill.deliveredTo.name == bill.billTo.name &&
        bill.deliveredTo.address == bill.billTo.address &&
        bill.deliveredTo.contact == bill.billTo.contact;
    _deliveredTo.name.text = bill.deliveredTo.name;
    _deliveredTo.address.text = bill.deliveredTo.address;
    _deliveredTo.contact.text = bill.deliveredTo.contact;
    _instructions.text = bill.instructions;
    for (final l in bill.lines) {
      _items.add(_Item.from(l));
    }
    if (_items.isEmpty) _items.add(_Item(bill.service));
  }

  void _addItem() => setState(
    // A new item starts as the same service as the last one.
    () => _items.add(
      _Item(_items.isEmpty ? ServiceKind.printing3d : _items.last.kind),
    ),
  );

  Bill _current() {
    final lines = [for (final i in _items) i.toLine()];
    return Bill(
      id: widget.billId ?? '',
      status: BillStatus.draft,
      service: Bill.serviceFor(lines),
      billTo: _billTo.toParty(),
      deliveredTo: _sameAsBillTo ? _billTo.toParty() : _deliveredTo.toParty(),
      lines: lines,
      instructions: _instructions.text.trim(),
    );
  }

  Future<void> _save() async {
    final bill = _current();
    if (bill.billTo.isEmpty) {
      setState(() => _nameError = 'Enter who the bill is for.');
      return;
    }
    setState(() {
      _nameError = null;
      _saving = true;
    });
    try {
      final id = await ref.read(billRepositoryProvider).saveDraft(bill);
      if (mounted) context.go('/billing/$id');
    } on BillFailure catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.billId != null;
    if (editing && !_loaded) {
      final existing = ref.watch(billProvider(widget.billId!));
      if (existing == null) {
        return PageScaffold(
          title: 'Edit draft',
          children: const [Text('Loading the bill…')],
        );
      }
      if (!existing.isDraft) {
        return PageScaffold(
          title: 'Edit draft',
          children: [
            const Text('This bill is issued and can no longer be edited.'),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => context.go('/billing/${existing.id}'),
              child: const Text('Back to the bill'),
            ),
          ],
        );
      }
      _load(existing);
    }

    final bill = _current();
    final theme = Theme.of(context);
    return PageScaffold(
      title: editing ? 'Edit draft' : 'New bill',
      subtitle: 'Saved as a draft. An admin issues it.',
      actions: [
        TextButton(
          onPressed: _saving
              ? null
              : () => context.go(
                  editing ? '/billing/${widget.billId}' : '/billing',
                ),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Saving…' : 'Save draft'),
        ),
      ],
      children: [
        BillSection(
          title: 'Bill to',
          child: _PartyForm(
            fields: _billTo,
            nameLabel: 'Name or institution',
            nameError: _nameError,
            onChanged: () => setState(() => _nameError = null),
          ),
        ),
        const SizedBox(height: 16),
        BillSection(
          title: 'Delivered to',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _sameAsBillTo,
                onChanged: (v) => setState(() => _sameAsBillTo = v ?? true),
                title: const Text('Same as bill to'),
              ),
              if (!_sameAsBillTo)
                _PartyForm(
                  fields: _deliveredTo,
                  nameLabel: 'Name or institution',
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        BillSection(
          title: 'Items',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'One bill can mix services: add a print, an engraving and '
                'guidance as separate items.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              for (var i = 0; i < _items.length; i++) ...[
                if (i > 0) const Divider(height: 36),
                _ItemEditor(
                  key: ObjectKey(_items[i]),
                  index: i,
                  item: _items[i],
                  onChanged: () => setState(() {}),
                  onRemove: _items.length > 1
                      ? () => setState(() => _items.removeAt(i).dispose())
                      : null,
                ),
              ],
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _addItem,
                icon: const Icon(Icons.add),
                label: const Text('Add item'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        BillSection(
          title: 'Total',
          child: BillTotals(bill: bill),
        ),
        const SizedBox(height: 16),
        BillSection(
          title: 'Instructions',
          child: TextField(
            controller: _instructions,
            minLines: 3,
            maxLines: 8,
            maxLength: 2000,
            decoration: InputDecoration(
              labelText: 'Printed under the items (optional)',
              helperText: 'Care or handling notes.',
              helperStyle: theme.textTheme.bodySmall,
              alignLabelWithHint: true,
            ),
          ),
        ),
      ],
    );
  }
}

class _PartyForm extends StatelessWidget {
  const _PartyForm({
    required this.fields,
    required this.nameLabel,
    this.nameError,
    this.onChanged,
  });
  final _PartyFields fields;
  final String nameLabel;
  final String? nameError;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TextField(
        controller: fields.name,
        textCapitalization: TextCapitalization.words,
        onChanged: (_) => onChanged?.call(),
        decoration: InputDecoration(labelText: nameLabel, errorText: nameError),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: fields.address,
        minLines: 1,
        maxLines: 3,
        decoration: const InputDecoration(labelText: 'Address (optional)'),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: fields.contact,
        keyboardType: TextInputType.phone,
        decoration: const InputDecoration(
          labelText: 'Phone or email (optional)',
        ),
      ),
    ],
  );
}

/// An item: its service picker, then the inputs that service needs.
class _ItemEditor extends StatelessWidget {
  const _ItemEditor({
    super.key,
    required this.index,
    required this.item,
    required this.onChanged,
    required this.onRemove,
  });
  final int index;
  final _Item item;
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
                  for (final k in _itemKinds)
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
          _JobEditor(item: item, onChanged: onChanged)
        else
          _LineEditor(index: index, fields: item.line, onChanged: onChanged),
      ],
    );
  }
}

class _JobEditor extends StatelessWidget {
  const _JobEditor({required this.item, required this.onChanged});
  final _Item item;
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
      bool whole = false,
    }) => TextField(
      controller: c,
      keyboardType: TextInputType.numberWithOptions(decimal: !whole),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(whole ? r'[0-9]' : r'[0-9.]')),
      ],
      onChanged: (_) => onChanged(),
      decoration: InputDecoration(
        labelText: label,
        prefixText: prefix,
        helperText: helper,
        helperMaxLines: 2,
      ),
    );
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
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                cell(field(f.items, 'Number of items', whole: true)),
                cell(field(f.hours, 'Duration per item (hours)')),
                cell(field(f.hourRate, 'Rate per hour', prefix: '₹ ')),
                if (printing) ...[
                  cell(field(f.grams, 'Weight per item (grams)')),
                  cell(field(f.gramRate, 'Rate per gram', prefix: '₹ ')),
                ] else
                  cell(field(f.itemCost, 'Cost of each item', prefix: '₹ ')),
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
class _LineEditor extends StatelessWidget {
  const _LineEditor({
    required this.index,
    required this.fields,
    required this.onChanged,
  });
  final int index;
  final _LineFields fields;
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
      decoration: InputDecoration(labelText: 'Item ${index + 1} description'),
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
        decoration: const InputDecoration(
          labelText: 'Amount',
          prefixText: '₹ ',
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
      decoration: const InputDecoration(labelText: 'Quantity'),
    );
    final unit = TextField(
      controller: fields.unit,
      onChanged: (_) => onChanged(),
      decoration: const InputDecoration(labelText: 'Unit'),
    );
    final rate = TextField(
      controller: fields.rate,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [number],
      onChanged: (_) => onChanged(),
      decoration: const InputDecoration(labelText: 'Rate', prefixText: '₹ '),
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
