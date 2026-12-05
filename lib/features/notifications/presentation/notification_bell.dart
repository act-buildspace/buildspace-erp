import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/brand_colors.dart';
import '../application/notifications_providers.dart';
import 'notifications_panel.dart';

/// Bell with a count. The count is text, so it does not rely on colour.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key, this.color});

  /// Icon colour, for use on the dark sidebar.
  final Color? color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(notificationsProvider).length;
    return IconButton(
      tooltip: count == 0
          ? 'Notifications'
          : 'Notifications, $count need${count == 1 ? 's' : ''} you',
      onPressed: () => showNotifications(context),
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text('$count'),
        backgroundColor: BrandColors.amber,
        textColor: BrandColors.ink,
        child: Icon(Icons.notifications_outlined, color: color),
      ),
    );
  }
}
