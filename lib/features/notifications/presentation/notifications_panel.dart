import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/brand_colors.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../application/notifications_providers.dart';
import '../domain/app_notification.dart';

/// Notifications open as a popover beside the sidebar on wide windows and as
/// a bottom sheet on phones.
Future<void> showNotifications(BuildContext context) {
  final wide = MediaQuery.sizeOf(context).width >= 600;
  if (wide) {
    return showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        alignment: Alignment.topLeft,
        insetPadding: const EdgeInsets.only(left: 16, top: 72, right: 16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440, maxHeight: 640),
          child: const NotificationsPanel(),
        ),
      ),
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.85,
    ),
    builder: (_) => const NotificationsPanel(),
  );
}

class NotificationsPanel extends ConsumerWidget {
  const NotificationsPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(notificationsProvider);
    final theme = Theme.of(context);
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      items.isEmpty
                          ? 'Notifications'
                          : 'Notifications (${items.length})',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Close notifications',
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const Divider(),
          if (items.isEmpty)
            const _AllCaughtUp()
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 4),
                itemCount: items.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (_, i) => _NotificationTile(
                  key: ValueKey(items[i].id),
                  item: items[i],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AllCaughtUp extends StatelessWidget {
  const _AllCaughtUp();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.check_circle_outline,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('You are all caught up', style: theme.textTheme.bodyLarge),
                const SizedBox(height: 2),
                Text(
                  'Sign-ins, requests and hand-overs that need you appear here.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatefulWidget {
  const _NotificationTile({super.key, required this.item});
  final AppNotification item;

  @override
  State<_NotificationTile> createState() => _NotificationTileState();
}

class _NotificationTileState extends State<_NotificationTile> {
  bool _busy = false;

  Future<void> _run(NotificationAction action) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirm = action.confirm;
    if (confirm != null) {
      final ok = await confirmDialog(
        context,
        title: confirm.title,
        body: confirm.body,
        confirmLabel: confirm.confirmLabel,
      );
      if (!ok || !mounted) return;
    }
    setState(() => _busy = true);
    String message;
    try {
      message = await action.run();
    } catch (_) {
      message = 'Could not complete that. Try again.';
    }
    if (mounted) setState(() => _busy = false);
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final item = widget.item;
    final dark = theme.brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: dark
                  ? BrandColors.amber.withValues(alpha: 0.16)
                  : BrandColors.amberTint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              item.icon,
              size: 20,
              color: dark ? BrandColors.amber : BrandColors.amberText,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title, style: theme.textTheme.titleSmall),
                if (item.body != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.body!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (item.actions.isNotEmpty || item.openPath != null) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final a in item.actions) _button(a),
                      if (item.openPath != null)
                        OutlinedButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            context.go(item.openPath!);
                          },
                          child: const Text('Open'),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _button(NotificationAction a) {
    final onPressed = _busy ? null : () => _run(a);
    final size = const Size(0, 40);
    return switch (a.style) {
      NotificationActionStyle.primary => FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(minimumSize: size),
        child: Text(a.label),
      ),
      NotificationActionStyle.secondary => OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(minimumSize: size),
        child: Text(a.label),
      ),
      NotificationActionStyle.quiet => TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(minimumSize: size),
        child: Text(a.label),
      ),
    };
  }
}
