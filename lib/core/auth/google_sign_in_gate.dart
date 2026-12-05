import 'package:google_sign_in/google_sign_in.dart';

/// `GoogleSignIn.instance` must be initialised exactly once. Sign-in and the
/// Drive copy both need it, so they share this one initialisation.
class GoogleSignInGate {
  const GoogleSignInGate._();

  static Future<void>? _ready;

  static Future<void> ensureInitialized() =>
      _ready ??= GoogleSignIn.instance.initialize().catchError((Object e) {
        _ready = null;
        throw e;
      });
}
