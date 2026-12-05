import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/app_user.dart';
import '../domain/user_directory.dart';
import 'people.dart';

/// Overridden in `main.dart` with the Firebase adapter once Firebase is ready.
final userDirectoryProvider = Provider<UserDirectory>(
  (ref) => const UnconfiguredUserDirectory(),
);

final allUsersProvider = StreamProvider<List<AppUser>>(
  (ref) => ref.watch(userDirectoryProvider).watchAll(),
);

final peopleViewProvider = Provider<AsyncValue<PeopleView>>(
  (ref) => ref.watch(allUsersProvider).whenData(PeopleView.from),
);

/// Outcome of an access change, ready to show to the admin.
class AccessResult {
  const AccessResult(this.message, {required this.ok});
  final String message;
  final bool ok;
}

/// Approve, change role, decline, deactivate, reactivate. No UI in here.
class AccessActions {
  const AccessActions(this._directory);
  final UserDirectory _directory;

  Future<AccessResult> approve(AppUser user, Role role) => _apply(
    user,
    role,
    true,
    '${user.name} approved as ${role.label.toLowerCase()}',
  );

  Future<AccessResult> decline(AppUser user) =>
      _apply(user, Role.pending, false, '${user.name} declined');

  Future<AccessResult> changeRole(AppUser user, Role role) => _apply(
    user,
    role,
    true,
    '${user.name} is now ${role.label.toLowerCase()}',
  );

  Future<AccessResult> deactivate(AppUser user) =>
      _apply(user, user.role, false, '${user.name} deactivated');

  /// A person who never had a role comes back as a member, not as pending.
  Future<AccessResult> reactivate(AppUser user) => _apply(
    user,
    user.role == Role.pending ? Role.member : user.role,
    true,
    '${user.name} can sign in again',
  );

  Future<AccessResult> _apply(
    AppUser user,
    Role role,
    bool active,
    String done,
  ) async {
    try {
      await _directory.setAccess(user.uid, role: role, active: active);
      return AccessResult(done, ok: true);
    } on UserDirectoryFailure catch (e) {
      return AccessResult(e.message, ok: false);
    }
  }
}

final accessActionsProvider = Provider<AccessActions>(
  (ref) => AccessActions(ref.watch(userDirectoryProvider)),
);
