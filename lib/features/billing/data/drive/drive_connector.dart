import '../../../../core/auth/auth_repository.dart';
import '../../../../core/auth/desktop_google_sign_in.dart';
import '../../domain/drive_client.dart';
import '../../domain/drive_connection.dart';

/// Connects the trust's Drive account once, from Windows: the system browser
/// with offline access, then the refresh token goes to the shared store.
class DriveConnector {
  DriveConnector(this._signIn, this._store);

  static const scope =
      '${DesktopGoogleSignIn.signInScopes} '
      'https://www.googleapis.com/auth/drive.file';

  final DesktopGoogleSignIn _signIn;
  final DriveConnectionStore _store;

  /// Returns the connected email, or null if the admin closed the browser.
  /// Throws [DriveFailure] when a different account was chosen.
  Future<String?> connect() async {
    final GoogleTokens? tokens;
    try {
      tokens = await _signIn.signIn(
        scopes: scope,
        loginHint: driveAccountEmail,
        offline: true,
      );
    } on AuthFailure catch (e) {
      throw DriveFailure(e.message);
    }
    if (tokens == null) return null;
    final email = tokens.email?.toLowerCase();
    if (email != driveAccountEmail.toLowerCase()) {
      throw DriveFailure(wrongDriveAccountMessage);
    }
    final refresh = tokens.refreshToken;
    if (refresh == null) {
      throw const DriveFailure(
        'Google did not allow offline access. Try connecting again.',
      );
    }
    await _store.save(DriveConnection(email: email!, refreshToken: refresh));
    return email;
  }
}
