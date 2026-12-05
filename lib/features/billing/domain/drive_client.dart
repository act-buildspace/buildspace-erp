import 'dart:typed_data';

/// Something went wrong talking to Google Drive. [message] is fit to show.
class DriveFailure implements Exception {
  const DriveFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Every bill copy goes to this Google account's Drive, whoever issued it.
const driveAccountEmail = 'actbuildspace@gmail.com';

String get wrongDriveAccountMessage =>
    'Sign in with $driveAccountEmail to connect Google Drive.';

const driveNotConnectedMessage =
    'Google Drive is not connected. An admin can connect it in Bill settings '
    'on Windows.';

/// Gives an OAuth access token for the `drive.file` scope of the trust's
/// Drive account. Throws [DriveFailure].
abstract interface class DriveAuthorizer {
  Future<String> accessToken();
}

/// The few Drive operations the bill archive needs. Real adapter:
/// `GoogleDriveClient`.
abstract interface class DriveClient {
  /// The id of folder [name] under [parentId] (My Drive when null), creating
  /// it when it is not there yet.
  Future<String> findOrCreateFolder(String name, {String? parentId});

  /// Uploads [bytes] as [name] in [parentId]. A file with the same name in
  /// that folder is replaced, so a retry never leaves a duplicate. Returns
  /// the file id.
  Future<String> uploadPdf({
    required String name,
    required String parentId,
    required Uint8List bytes,
  });
}
