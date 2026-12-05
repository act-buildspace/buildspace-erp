import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/drive_providers.dart';
import '../../domain/drive_client.dart';
import 'bill_actions.dart';
import 'bill_widgets.dart';
import 'copy_status_row.dart';

/// Whether the trust's Google Drive is connected, and a way to connect it.
/// Every issued bill is copied to that one Drive, whoever issues it.
class DriveConnectionCard extends ConsumerWidget {
  const DriveConnectionCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connection = ref.watch(driveConnectionProvider);
    final email = connection.value?.email;

    Future<String?> connect() async {
      try {
        final connected = await ref.read(driveConnectorProvider).connect();
        return connected == null
            ? null
            : 'Google Drive connected to $connected.';
      } on DriveFailure catch (e) {
        return e.message;
      } catch (_) {
        return 'Could not connect Google Drive. Try again.';
      }
    }

    return BillSection(
      title: 'Google Drive',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (connection.isLoading)
            const Text('Checking the Google Drive connection.')
          else if (email != null)
            CopyStatusRow(
              icon: Icons.cloud_done_outlined,
              text: 'Bills are copied to the Drive of $email.',
            )
          else
            const CopyStatusRow(
              icon: Icons.cloud_off_outlined,
              text:
                  'Not connected. Issued bills are not copied to Google Drive.',
            ),
          const SizedBox(height: 16),
          if (canConnectDrive)
            OutlinedButton.icon(
              onPressed: () => runBillAction(context, connect),
              icon: const Icon(Icons.link),
              label: Text(
                email == null ? 'Connect $driveAccountEmail' : 'Connect again',
              ),
            )
          else if (email == null)
            const Text('Connect it from the Windows app, in Bill settings.'),
        ],
      ),
    );
  }
}
