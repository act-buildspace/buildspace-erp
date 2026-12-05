import '../../../core/auth/app_user.dart';

/// Wording for the confirmation step, shared by the People screen and the
/// notifications so both ask the same thing.
class AccessConfirmation {
  const AccessConfirmation({
    required this.title,
    required this.body,
    required this.confirmLabel,
  });

  final String title;
  final String body;
  final String confirmLabel;

  factory AccessConfirmation.approve(AppUser user, Role role) {
    final lead = role == Role.lead;
    return AccessConfirmation(
      title: 'Approve ${user.name} as ${role.label.toLowerCase()}?',
      body: lead
          ? '${user.email} will be able to approve requests, manage projects '
                'and draft bills, as well as everything a member can do.'
          : '${user.email} will be able to use inventory, projects, '
                'requests and reports.',
      confirmLabel: lead ? 'Approve as project lead' : 'Approve as member',
    );
  }

  factory AccessConfirmation.decline(AppUser user) => AccessConfirmation(
    title: 'Decline ${user.name}?',
    body:
        '${user.email} will not be able to use BuildSpace. You can '
        'reactivate them later from People and access.',
    confirmLabel: 'Decline ${user.name.split(' ').first}',
  );
}
