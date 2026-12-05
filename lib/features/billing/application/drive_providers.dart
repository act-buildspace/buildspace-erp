import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/desktop_google_sign_in.dart';
import '../data/drive/drive_bill_archive.dart';
import '../data/drive/drive_connector.dart';
import '../data/drive/google_drive_client.dart';
import '../data/drive/stored_token_authorizer.dart';
import '../domain/bill_archive.dart';
import '../domain/drive_connection.dart';

/// Overridden in `main.dart` with the Firestore store once Firebase is ready.
final driveConnectionStoreProvider = Provider<DriveConnectionStore>(
  (ref) => const UnconnectedDriveStore(),
);

/// The trust's Drive connection, for Bill settings.
final driveConnectionProvider = StreamProvider<DriveConnection?>(
  (ref) => ref.watch(driveConnectionStoreProvider).watch(),
);

/// The Drive copy goes to the trust account's Drive, using the stored
/// connection, whoever is signed in. Tests override this.
final driveArchiveProvider = Provider<BillArchive>((ref) {
  final authorizer = StoredTokenAuthorizer(
    ref.watch(driveConnectionStoreProvider),
    clientId: DesktopGoogleSignIn.configuredClientId,
    clientSecret: DesktopGoogleSignIn.configuredClientSecret,
  );
  return DriveBillArchive(GoogleDriveClient(authorizer));
});

/// Connecting needs the browser sign-in, which only Windows has.
bool get canConnectDrive => Platform.isWindows;

final driveConnectorProvider = Provider<DriveConnector>(
  (ref) => DriveConnector(
    DesktopGoogleSignIn(
      clientId: DesktopGoogleSignIn.configuredClientId,
      clientSecret: DesktopGoogleSignIn.configuredClientSecret,
    ),
    ref.watch(driveConnectionStoreProvider),
  ),
);
