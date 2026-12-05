import '../../../../core/auth/auth_repository.dart';
import '../../../../core/auth/desktop_google_sign_in.dart';
import '../../domain/drive_client.dart';

/// Windows: the system browser and a loopback redirect, asking for the
/// `drive.file` scope. The token is kept in memory until it expires, so the
/// browser opens at most once an hour, never for every bill.
class DesktopDriveAuthorizer implements DriveAuthorizer {
  DesktopDriveAuthorizer(this._signIn, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  static const scope =
      '${DesktopGoogleSignIn.signInScopes} '
      'https://www.googleapis.com/auth/drive.file';

  final DesktopGoogleSignIn _signIn;
  final DateTime Function() _now;
  String? _token;
  DateTime _expires = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  Future<String> accessToken() async {
    final cached = _token;
    if (cached != null && _now().isBefore(_expires)) return cached;
    final GoogleTokens? tokens;
    try {
      tokens = await _signIn.signIn(
        scopes: scope,
        loginHint: driveAccountEmail,
      );
    } on AuthFailure catch (e) {
      throw DriveFailure(e.message);
    }
    if (tokens != null &&
        tokens.email?.toLowerCase() != driveAccountEmail.toLowerCase()) {
      throw DriveFailure(wrongDriveAccountMessage);
    }
    final token = tokens?.accessToken;
    if (tokens == null || token == null) {
      throw const DriveFailure('Google Drive access was not allowed.');
    }
    _token = token;
    // Renew a minute early so a token never runs out mid-upload.
    _expires = _now().add(
      (tokens.expiresIn ?? const Duration(minutes: 55)) -
          const Duration(minutes: 1),
    );
    return token;
  }
}
