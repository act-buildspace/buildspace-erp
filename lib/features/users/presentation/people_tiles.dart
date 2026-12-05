import 'package:flutter/material.dart';

import '../../../app/theme/brand_colors.dart';
import '../../../core/auth/app_user.dart';

class _Row extends StatelessWidget {
  const _Row({required this.user, this.trailing, this.note, this.badge});
  final AppUser user;
  final Widget? trailing;
  final String? note;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outline),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 220, maxWidth: 420),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: BrandColors.amber,
                  foregroundColor: BrandColors.ink,
                  child: Text(
                    user.initials,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              user.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                          if (badge != null) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                badge!,
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        note ?? user.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).hintColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// A sign-in waiting for a decision. Each waiting row keeps its own primary.
class WaitingTile extends StatelessWidget {
  const WaitingTile({
    super.key,
    required this.user,
    required this.onApprove,
    required this.onDecline,
  });

  final AppUser user;
  final ValueChanged<Role> onApprove;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) => _Row(
    user: user,
    trailing: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton(
          onPressed: () => onApprove(Role.member),
          child: const Text('Approve as member'),
        ),
        OutlinedButton(
          onPressed: () => onApprove(Role.lead),
          child: const Text('As project lead'),
        ),
        TextButton(onPressed: onDecline, child: const Text('Decline')),
      ],
    ),
  );
}

class PersonTile extends StatelessWidget {
  const PersonTile({
    super.key,
    required this.user,
    required this.isMe,
    required this.onRole,
    required this.onActive,
  });

  final AppUser user;
  final bool isMe;
  final ValueChanged<Role> onRole;
  final ValueChanged<bool> onActive;

  static const _assignable = [Role.member, Role.lead, Role.admin];

  @override
  Widget build(BuildContext context) {
    final inactive = !user.active;
    return _Row(
      user: user,
      note: inactive ? '${user.email} · deactivated' : user.email,
      badge: isMe ? 'You · ${user.role.label}' : null,
      trailing: isMe
          ? null
          : Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (!inactive)
                  DropdownButton<Role>(
                    value: _assignable.contains(user.role)
                        ? user.role
                        : Role.member,
                    underline: const SizedBox.shrink(),
                    onChanged: (r) {
                      if (r != null && r != user.role) onRole(r);
                    },
                    items: [
                      for (final r in _assignable)
                        DropdownMenuItem(value: r, child: Text(r.label)),
                    ],
                  ),
                OutlinedButton(
                  onPressed: () => onActive(inactive),
                  child: Text(inactive ? 'Reactivate' : 'Deactivate'),
                ),
              ],
            ),
    );
  }
}
