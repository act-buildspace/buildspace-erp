import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/auth/google_sign_in_gate.dart';
import '../../domain/drive_client.dart';

/// Android: asks Google Play services for a `drive.file` token for
/// [driveAccountEmail]. The admin picks that account once; after that it is
/// silent, otherwise Google's consent sheet shows.
class MobileDriveAuthorizer implements DriveAuthorizer {
  static const scopes = ['https://www.googleapis.com/auth/drive.file'];

  GoogleSignInAccount? _account;

  @override
  Future<String> accessToken() async {
    try {
      await GoogleSignInGate.ensureInitialized();
      var account = _account;
      if (account == null) {
        account = await GoogleSignIn.instance.authenticate(scopeHint: scopes);
        if (account.email.toLowerCase() != driveAccountEmail.toLowerCase()) {
          await GoogleSignIn.instance.signOut();
          throw DriveFailure(wrongDriveAccountMessage);
        }
        _account = account;
      }
      final client = account.authorizationClient;
      final auth =
          await client.authorizationForScopes(scopes) ??
          await client.authorizeScopes(scopes);
      return auth.accessToken;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const DriveFailure('Google Drive access was not allowed.');
      }
      throw DriveFailure(
        'Google Drive sign-in failed: ${e.description ?? e.code.name}',
      );
    }
  }
}
