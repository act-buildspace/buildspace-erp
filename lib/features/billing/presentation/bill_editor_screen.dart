import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/page_scaffold.dart';
import '../application/billing_providers.dart';
import '../domain/bill.dart';
import '../domain/bill_repository.dart';
import 'bill_editor_fields.dart';
import 'bill_item_editors.dart';
import 'bill_widgets.dart';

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
  final _billTo = PartyFields();
  final _deliveredTo = PartyFields();
  final _instructions = TextEditingController();
  final _items = <EditorItem>[];
  var _sameAsBillTo = true;
  var _loaded = false;
  var _saving = false;
  var _showErrors = false;

  @override
  void initState() {
    super.initState();
    if (widget.billId == null) _items.add(EditorItem(ServiceKind.printing3d));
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
      _items.add(EditorItem.from(l));
    }
    if (_items.isEmpty) _items.add(EditorItem(bill.service));
  }

  void _addItem() => setState(
    // A new item starts as the same service as the last one.
    () => _items.add(
      EditorItem(_items.isEmpty ? ServiceKind.printing3d : _items.last.kind),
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

  bool get _fieldsComplete =>
      _billTo.isComplete &&
      (_sameAsBillTo || _deliveredTo.isComplete) &&
      _items.every((i) => i.isComplete);

  void _tell(String message) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _save() async {
    final bill = _current();
    final fieldsOk = _fieldsComplete;
    final costOk = bill.subtotalPaise > 0;
    if (!fieldsOk || !costOk) {
      setState(() => _showErrors = true);
      _tell(
        fieldsOk
            ? 'Add at least one item that costs more than ₹0.'
            : 'Fill in the fields marked below to save.',
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final id = await ref.read(billRepositoryProvider).saveDraft(bill);
      if (mounted) context.go('/billing/$id');
    } on BillFailure catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _tell(e.message);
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
          child: PartyForm(
            fields: _billTo,
            showErrors: _showErrors,
            onChanged: () => setState(() {}),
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
                PartyForm(
                  fields: _deliveredTo,
                  showErrors: _showErrors,
                  onChanged: () => setState(() {}),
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
                ItemEditor(
                  key: ObjectKey(_items[i]),
                  index: i,
                  item: _items[i],
                  showErrors: _showErrors,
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BillTotals(bill: bill),
              if (_showErrors && bill.subtotalPaise <= 0) ...[
                const SizedBox(height: 8),
                Text(
                  'Add at least one item that costs more than ₹0.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
            ],
          ),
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
