import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/auth/google_sign_in_gate.dart';
import '../../domain/drive_client.dart';

/// Android: asks Google Play services for a `drive.file` token. Silent when
/// the admin has already agreed, otherwise shows Google's consent sheet.
class MobileDriveAuthorizer implements DriveAuthorizer {
  static const scopes = ['https://www.googleapis.com/auth/drive.file'];

  @override
  Future<String> accessToken() async {
    try {
      await GoogleSignInGate.ensureInitialized();
      final client = GoogleSignIn.instance.authorizationClient;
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
