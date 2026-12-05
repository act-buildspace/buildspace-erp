import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/providers.dart';
import '../../../shared/widgets/async_states.dart';
import '../../../shared/widgets/page_scaffold.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../application/access_confirmation.dart';
import '../application/people.dart';
import '../application/users_providers.dart';
import 'people_tiles.dart';

/// Admin: approve sign-ins, set roles, deactivate people.
class PeopleScreen extends ConsumerWidget {
  const PeopleScreen({super.key});

  Future<void> _run(BuildContext context, Future<AccessResult> action) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await action;
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(result.message)));
  }

  /// Approving and declining always take a second step.
  Future<void> _confirmThenRun(
    BuildContext context,
    AccessConfirmation c,
    Future<AccessResult> Function() action,
  ) async {
    final ok = await confirmDialog(
      context,
      title: c.title,
      body: c.body,
      confirmLabel: c.confirmLabel,
    );
    if (ok && context.mounted) await _run(context, action());
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.watch(accessActionsProvider);
    final me = ref.watch(sessionProvider).value?.uid;

    return PageScaffold(
      title: 'People and access',
      subtitle: 'Approve sign-ins and set what each person can do',
      children: [
        ...ref
            .watch(peopleViewProvider)
            .when(
              loading: () => const [SkeletonList()],
              error: (_, _) => [
                ErrorRetry(
                  message: 'Could not load people.',
                  onRetry: () => ref.invalidate(allUsersProvider),
                ),
              ],
              data: (view) => _sections(context, view, actions, me),
            ),
      ],
    );
  }

  List<Widget> _sections(
    BuildContext context,
    PeopleView view,
    AccessActions actions,
    String? me,
  ) {
    final text = Theme.of(context).textTheme;
    return [
      Text('Waiting for approval', style: text.titleMedium),
      const SizedBox(height: 8),
      if (view.waiting.isEmpty)
        const EmptyNote('No one is waiting. New sign-ins appear here.')
      else
        for (final u in view.waiting)
          WaitingTile(
            user: u,
            onApprove: (role) => _confirmThenRun(
              context,
              AccessConfirmation.approve(u, role),
              () => actions.approve(u, role),
            ),
            onDecline: () => _confirmThenRun(
              context,
              AccessConfirmation.decline(u),
              () => actions.decline(u),
            ),
          ),
      const SizedBox(height: 32),
      Text('Everyone else', style: text.titleMedium),
      const SizedBox(height: 8),
      if (view.others.isEmpty)
        const EmptyNote('Approved people will be listed here.')
      else
        for (final u in view.others)
          PersonTile(
            user: u,
            isMe: u.uid == me,
            onRole: (role) => _run(context, actions.changeRole(u, role)),
            onActive: (active) => _run(
              context,
              active ? actions.reactivate(u) : actions.deactivate(u),
            ),
          ),
    ];
  }
}
