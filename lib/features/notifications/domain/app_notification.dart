import 'package:flutter/material.dart';

enum NotificationActionStyle { primary, secondary, quiet }

/// A button inside a notification. `run` does the work and returns the
/// message to show afterwards.
class NotificationAction {
  const NotificationAction({
    required this.label,
    required this.run,
    this.style = NotificationActionStyle.secondary,
    this.confirm,
  });

  final String label;
  final NotificationActionStyle style;
  final Future<String> Function() run;

  /// When set, the button first asks for a second, explicit confirmation.
  final NotificationConfirm? confirm;
}

class NotificationConfirm {
  const NotificationConfirm({
    required this.title,
    required this.body,
    required this.confirmLabel,
  });
  final String title;
  final String body;
  final String confirmLabel;
}

/// Something that needs a person. Notifications are derived from live data
/// (for example people waiting for approval), so they leave the list the
/// moment they are dealt with and need no read or unread bookkeeping.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.icon,
    required this.title,
    this.body,
    this.actions = const [],
    this.openPath,
  });

  final String id;
  final IconData icon;
  final String title;
  final String? body;
  final List<NotificationAction> actions;

  /// Where "Open" goes when the item has no inline actions.
  final String? openPath;
}
