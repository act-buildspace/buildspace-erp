import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/page_scaffold.dart';
import '../application/billing_providers.dart';
import '../domain/bill.dart';
import '../domain/bill_repository.dart';
import '../domain/money.dart';
import 'bill_widgets.dart';

class _LineFields {
  _LineFields({
    String description = '',
    String qty = '',
    String unit = '',
    String rate = '',
  }) : description = TextEditingController(text: description),
       quantity = TextEditingController(text: qty),
       unit = TextEditingController(text: unit),
       rate = TextEditingController(text: rate);

  factory _LineFields.from(BillLine l) => _LineFields(
    description: l.description,
    qty: l.quantity == l.quantity.roundToDouble()
        ? l.quantity.toInt().toString()
        : l.quantity.toString(),
    unit: l.unit,
    rate: Money.format(l.ratePaise),
  );

  final TextEditingController description;
  final TextEditingController quantity;
  final TextEditingController unit;
  final TextEditingController rate;

  BillLine toLine() => BillLine(
    description: description.text.trim(),
    quantity: double.tryParse(quantity.text.trim()) ?? 0,
    unit: unit.text.trim(),
    ratePaise: Money.parsePaise(rate.text) ?? 0,
  );

  void dispose() {
    description.dispose();
    quantity.dispose();
    unit.dispose();
    rate.dispose();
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
  final _lines = <_LineFields>[];
  var _service = ServiceKind.printing3d;
  var _sameAsBillTo = true;
  var _loaded = false;
  var _saving = false;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    if (widget.billId == null) _addLine();
  }

  @override
  void dispose() {
    _billTo.dispose();
    _deliveredTo.dispose();
    _instructions.dispose();
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  void _load(Bill bill) {
    _loaded = true;
    _service = bill.service;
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
      _lines.add(_LineFields.from(l));
    }
    if (_lines.isEmpty) _addLine();
  }

  void _addLine() => _lines.add(_LineFields(unit: _service.defaultUnit));

  Bill _current() => Bill(
    id: widget.billId ?? '',
    status: BillStatus.draft,
    service: _service,
    billTo: _billTo.toParty(),
    deliveredTo: _sameAsBillTo ? _billTo.toParty() : _deliveredTo.toParty(),
    lines: [for (final l in _lines) l.toLine()],
    instructions: _instructions.text.trim(),
  );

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
          title: 'Service',
          child: DropdownButtonFormField<ServiceKind>(
            initialValue: _service,
            decoration: const InputDecoration(
              labelText: 'What is this bill for?',
            ),
            items: [
              for (final s in ServiceKind.values)
                DropdownMenuItem(value: s, child: Text(s.label)),
            ],
            onChanged: (s) {
              if (s == null) return;
              setState(() {
                for (final l in _lines) {
                  if (l.unit.text.trim().isEmpty ||
                      l.unit.text == _service.defaultUnit) {
                    l.unit.text = s.defaultUnit;
                  }
                }
                _service = s;
              });
            },
          ),
        ),
        const SizedBox(height: 16),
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
              for (var i = 0; i < _lines.length; i++) ...[
                if (i > 0) const Divider(height: 28),
                _LineEditor(
                  index: i,
                  fields: _lines[i],
                  onChanged: () => setState(() {}),
                  onRemove: _lines.length > 1
                      ? () => setState(() => _lines.removeAt(i).dispose())
                      : null,
                ),
              ],
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => setState(_addLine),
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
              helperText: 'Care or handling notes for this service.',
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

class _LineEditor extends StatelessWidget {
  const _LineEditor({
    required this.index,
    required this.fields,
    required this.onChanged,
    required this.onRemove,
  });
  final int index;
  final _LineFields fields;
  final VoidCallback onChanged;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final amount = fields.toLine().amountPaise;
    final number = FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'));

    final description = TextField(
      controller: fields.description,
      textCapitalization: TextCapitalization.sentences,
      onChanged: (_) => onChanged(),
      decoration: InputDecoration(labelText: 'Item ${index + 1} description'),
    );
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
    final remove = IconButton(
      tooltip: 'Remove item ${index + 1}',
      onPressed: onRemove,
      icon: const Icon(Icons.delete_outline),
    );

    return LayoutBuilder(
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
              remove,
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
                remove,
              ],
            ),
          ],
        );
      },
    );
  }
}
