import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/app_user.dart';
import '../../../core/auth/providers.dart';
import '../../users/application/users_providers.dart';
import '../../users/application/access_confirmation.dart';
import '../domain/app_notification.dart';

/// Waiting sign-ins, for admins. Approve or decline without leaving the list.
final _signInNotifications = Provider<List<AppNotification>>((ref) {
  if (ref.watch(roleProvider) != Role.admin) return const [];
  final people = ref.watch(peopleViewProvider).value;
  if (people == null) return const [];
  final actions = ref.read(accessActionsProvider);
  NotificationConfirm ask(AccessConfirmation c) => NotificationConfirm(
    title: c.title,
    body: c.body,
    confirmLabel: c.confirmLabel,
  );
  return [
    for (final u in people.waiting)
      AppNotification(
        id: 'signin:${u.uid}',
        icon: Icons.person_add_alt_1_outlined,
        title: '${u.name} asked to join',
        body: u.email,
        actions: [
          NotificationAction(
            label: 'Approve as member',
            style: NotificationActionStyle.primary,
            confirm: ask(AccessConfirmation.approve(u, Role.member)),
            run: () async => (await actions.approve(u, Role.member)).message,
          ),
          NotificationAction(
            label: 'As project lead',
            confirm: ask(AccessConfirmation.approve(u, Role.lead)),
            run: () async => (await actions.approve(u, Role.lead)).message,
          ),
          NotificationAction(
            label: 'Decline',
            style: NotificationActionStyle.quiet,
            confirm: ask(AccessConfirmation.decline(u)),
            run: () async => (await actions.decline(u)).message,
          ),
        ],
      ),
  ];
});

/// Every source, newest concerns first. Later phases add sources here:
/// requests to approve (leads), stock hand-overs, bills unpaid (admin),
/// tasks due (members). Each is a provider returning the same list type.
final notificationsProvider = Provider<List<AppNotification>>(
  (ref) => [...ref.watch(_signInNotifications)],
);
