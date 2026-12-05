import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/auth/firebase_auth_repository.dart';
import 'core/auth/providers.dart';
import 'features/billing/application/billing_documents.dart';
import 'features/billing/application/billing_providers.dart';
import 'features/billing/application/drive_providers.dart';
import 'features/billing/data/drive/firebase_drive_connection_store.dart';
import 'features/billing/data/firebase_bill_repository.dart';
import 'features/billing/data/firebase_billing_settings_repository.dart';
import 'features/users/application/users_providers.dart';
import 'features/users/data/firebase_user_directory.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  var firebaseReady = false;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    firebaseReady = true;
  } on UnsupportedError catch (e) {
    // Placeholder firebase_options.dart: the app opens with a setup notice.
    debugPrint('Firebase not configured: ${e.message}');
  } on FirebaseException catch (e) {
    // A configured project that fails to start is a real fault: show it.
    debugPrint('Firebase failed to start: ${e.code} ${e.message}');
    rethrow;
  }

  runApp(
    ProviderScope(
      overrides: [
        firebaseReadyProvider.overrideWithValue(firebaseReady),
        if (firebaseReady)
          authRepositoryProvider.overrideWith(
            (ref) => FirebaseAuthRepository(),
          ),
        if (firebaseReady)
          billRepositoryProvider.overrideWith(
            (ref) => FirebaseBillRepository(),
          ),
        if (firebaseReady)
          billingSettingsRepositoryProvider.overrideWith(
            (ref) => FirebaseBillingSettingsRepository(),
          ),
        if (firebaseReady)
          driveConnectionStoreProvider.overrideWith(
            (ref) => FirebaseDriveConnectionStore(),
          ),
        if (firebaseReady)
          userDirectoryProvider.overrideWith((ref) => FirebaseUserDirectory()),
      ],
      child: const BuildSpaceApp(),
    ),
  );
}
