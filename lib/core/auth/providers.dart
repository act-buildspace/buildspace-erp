import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_user.dart';
import 'auth_repository.dart';

/// Overridden in `main.dart` with the real repository once Firebase is ready.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => const UnconfiguredAuthRepository(),
);

/// True when Firebase initialised. Overridden in `main.dart`.
final firebaseReadyProvider = Provider<bool>((ref) => false);

/// The signed-in user, null when signed out, loading on first emit.
final sessionProvider = StreamProvider<AppUser?>(
  (ref) => ref.watch(authRepositoryProvider).watchUser(),
);

/// Role of the current user. Signed-out users count as pending.
final roleProvider = Provider<Role>((ref) {
  final user = ref.watch(sessionProvider).value;
  return user?.effectiveRole ?? Role.pending;
});
