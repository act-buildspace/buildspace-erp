import 'app_user.dart';

/// Thrown when sign-in cannot continue (cancelled, unsupported, offline...).
class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

abstract class AuthRepository {
  /// Emits the signed-in user (with role) or null when signed out.
  Stream<AppUser?> watchUser();

  Future<void> signInWithGoogle();

  Future<void> signOut();
}

/// Used when Firebase has not been configured yet, so the app still opens.
class UnconfiguredAuthRepository implements AuthRepository {
  const UnconfiguredAuthRepository();

  @override
  Stream<AppUser?> watchUser() => Stream.value(null);

  @override
  Future<void> signInWithGoogle() => Future.error(
    const AuthFailure(
      'Firebase is not set up yet. Run "flutterfire configure" first.',
    ),
  );

  @override
  Future<void> signOut() async {}
}
