import 'package:flutter/material.dart';

import '../../domain/bill.dart';
import 'editor_fields.dart';
import 'job_item_form.dart';
import 'line_item_form.dart';

/// One item on a bill: its service picker, then the inputs that service needs.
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

  /// Null when this is the only item, which cannot be removed.
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => Column(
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
        JobItemForm(item: item, showErrors: showErrors, onChanged: onChanged)
      else
        LineItemForm(
          index: index,
          fields: item.line,
          showErrors: showErrors,
          onChanged: onChanged,
        ),
    ],
  );
}
