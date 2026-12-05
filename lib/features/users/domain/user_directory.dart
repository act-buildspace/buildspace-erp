import '../../../core/auth/app_user.dart';

/// Who is in the club and what access they have. Admin features only.
abstract class UserDirectory {
  Stream<List<AppUser>> watchAll();

  /// Sets role and active flag. Fails with [UserDirectoryFailure].
  Future<void> setAccess(
    String uid, {
    required Role role,
    required bool active,
  });
}

class UserDirectoryFailure implements Exception {
  const UserDirectoryFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Used until Firebase is configured: nobody to list, nothing to change.
class UnconfiguredUserDirectory implements UserDirectory {
  const UnconfiguredUserDirectory();

  @override
  Stream<List<AppUser>> watchAll() => Stream.value(const []);

  @override
  Future<void> setAccess(
    String uid, {
    required Role role,
    required bool active,
  }) => Future.error(
    const UserDirectoryFailure('Firebase is not set up on this build.'),
  );
}
