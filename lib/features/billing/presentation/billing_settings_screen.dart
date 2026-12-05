import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/async_states.dart';
import '../../../shared/widgets/page_scaffold.dart';
import '../application/billing_documents.dart';
import '../domain/bill_repository.dart';
import '../domain/billing_settings.dart';
import 'widgets/bill_widgets.dart';
import 'widgets/drive_connection_card.dart';

const _maxImageBytes = 200 * 1024;

/// Trust details and images printed on every bill. Admin only.
class BillingSettingsScreen extends ConsumerWidget {
  const BillingSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(billingSettingsProvider);
    return PageScaffold(
      title: 'Bill settings',
      subtitle: 'Printed on every bill when it is issued',
      actions: [
        TextButton.icon(
          onPressed: () => context.go('/billing'),
          icon: const Icon(Icons.arrow_back),
          label: const Text('Billing'),
        ),
      ],
      children: [
        settings.when(
          loading: () => const SkeletonList(rows: 3),
          error: (_, _) => ErrorRetry(
            message: 'Could not load the settings. Check your connection.',
            onRetry: () => ref.invalidate(billingSettingsProvider),
          ),
          data: (s) => _SettingsForm(initial: s),
        ),
        const SizedBox(height: 16),
        const DriveConnectionCard(),
      ],
    );
  }
}

class _SettingsForm extends ConsumerStatefulWidget {
  const _SettingsForm({required this.initial});
  final BillingSettings initial;

  @override
  ConsumerState<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends ConsumerState<_SettingsForm> {
  late final _name = TextEditingController(text: widget.initial.signatoryName);
  late final _designation = TextEditingController(
    text: widget.initial.signatoryDesignation,
  );
  late final _bank = TextEditingController(text: widget.initial.bankDetails);
  late final _upi = TextEditingController(text: widget.initial.upiId);
  late Uint8List? _signature = widget.initial.signature;
  late Uint8List? _seal = widget.initial.seal;
  late Uint8List? _upiQr = widget.initial.upiQr;
  var _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _designation.dispose();
    _bank.dispose();
    _upi.dispose();
    super.dispose();
  }

  void _say(String message) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<Uint8List?> _pick() async {
    final file = await FilePicker.pickFile(
      dialogTitle: 'Choose an image',
      type: FileType.image,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    if (bytes.length > _maxImageBytes) {
      if (mounted) {
        _say(
          'That image is ${(bytes.length / 1024).round()} KB. '
          'Choose one under 200 KB.',
        );
      }
      return null;
    }
    return bytes;
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref
          .read(billingSettingsRepositoryProvider)
          .save(
            BillingSettings(
              signatoryName: _name.text.trim(),
              signatoryDesignation: _designation.text.trim(),
              bankDetails: _bank.text.trim(),
              upiId: _upi.text.trim(),
              signature: _signature,
              seal: _seal,
              upiQr: _upiQr,
            ),
          );
      if (mounted) _say('Bill settings saved');
    } on BillFailure catch (e) {
      if (mounted) _say(e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BillSection(
          title: 'Signatory',
          child: Column(
            children: [
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _designation,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Designation'),
              ),
              const SizedBox(height: 16),
              _ImagePick(
                label: 'Signature',
                bytes: _signature,
                onPick: () async {
                  final b = await _pick();
                  if (b != null) setState(() => _signature = b);
                },
                onClear: () => setState(() => _signature = null),
              ),
              const SizedBox(height: 12),
              _ImagePick(
                label: 'Seal',
                bytes: _seal,
                onPick: () async {
                  final b = await _pick();
                  if (b != null) setState(() => _seal = b);
                },
                onClear: () => setState(() => _seal = null),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        BillSection(
          title: 'Payment details',
          child: Column(
            children: [
              TextField(
                controller: _bank,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(
                  labelText: 'Bank details',
                  helperText:
                      'One detail per line: account name, number, IFSC, branch.',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _upi,
                decoration: const InputDecoration(labelText: 'UPI ID'),
              ),
              const SizedBox(height: 16),
              _ImagePick(
                label: 'UPI QR image',
                bytes: _upiQr,
                onPick: () async {
                  final b = await _pick();
                  if (b != null) setState(() => _upiQr = b);
                },
                onClear: () => setState(() => _upiQr = null),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Saving…' : 'Save settings'),
        ),
      ],
    );
  }
}

class _ImagePick extends StatelessWidget {
  const _ImagePick({
    required this.label,
    required this.bytes,
    required this.onPick,
    required this.onClear,
  });
  final String label;
  final Uint8List? bytes;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.colorScheme.outline),
          ),
          padding: const EdgeInsets.all(6),
          child: bytes == null
              ? Icon(
                  Icons.image_outlined,
                  color: theme.colorScheme.onSurfaceVariant,
                )
              : Image.memory(bytes!, fit: BoxFit.contain),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.titleSmall),
              Text(
                bytes == null
                    ? 'Not added'
                    : '${(bytes!.length / 1024).round()} KB',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        OutlinedButton(
          onPressed: onPick,
          child: Text(bytes == null ? 'Choose image' : 'Replace'),
        ),
        if (bytes != null)
          IconButton(
            tooltip: 'Remove $label',
            onPressed: onClear,
            icon: const Icon(Icons.close),
          ),
      ],
    );
  }
}
