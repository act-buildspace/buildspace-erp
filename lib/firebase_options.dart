import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Android values come from google-services.json. Windows uses the Firebase
/// Web app config (the Firebase Flutter plugin has no separate Windows app).
class DefaultFirebaseOptions {
  const DefaultFirebaseOptions._();

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) throw UnsupportedError('Web is not a supported platform.');
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => android,
      TargetPlatform.windows => windows,
      _ => throw UnsupportedError(
        'Firebase is not configured for this platform.',
      ),
    };
  }

  static const android = FirebaseOptions(
    apiKey: 'AIzaSyAJcRC8ZrGtRWGByJG5gKcXWKrgD2q4XZY',
    appId: '1:225189646759:android:958e973706b468bf56e682',
    messagingSenderId: '225189646759',
    projectId: 'buildspace-erp',
  );

  static const windows = FirebaseOptions(
    apiKey: 'AIzaSyAwPdYLWtBF4p8Ff3_lVTU11b3wfQF97OA',
    appId: '1:225189646759:web:b985306e644a970f56e682',
    messagingSenderId: '225189646759',
    projectId: 'buildspace-erp',
    authDomain: 'buildspace-erp.firebaseapp.com',
  );
}
