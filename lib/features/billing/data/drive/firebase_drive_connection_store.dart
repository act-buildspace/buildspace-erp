import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/drive_client.dart';
import '../../domain/drive_connection.dart';

/// `settings/drive`. The rules let only admins read or write it.
class FirebaseDriveConnectionStore implements DriveConnectionStore {
  FirebaseDriveConnectionStore({FirebaseFirestore? firestore})
    : _doc = (firestore ?? FirebaseFirestore.instance)
          .collection('settings')
          .doc('drive');

  final DocumentReference<Map<String, dynamic>> _doc;

  static DriveConnection? _from(DocumentSnapshot<Map<String, dynamic>> snap) {
    final d = snap.data();
    final email = d?['email'] as String?;
    final token = d?['refreshToken'] as String?;
    if (email == null || token == null || token.isEmpty) return null;
    return DriveConnection(email: email, refreshToken: token);
  }

  @override
  Stream<DriveConnection?> watch() => _doc.snapshots().map(_from);

  @override
  Future<DriveConnection?> read() async => _from(await _doc.get());

  @override
  Future<void> save(DriveConnection c) async {
    try {
      await _doc.set({'email': c.email, 'refreshToken': c.refreshToken});
    } on FirebaseException catch (e) {
      throw DriveFailure(
        'Could not save the Google Drive connection (${e.code}). '
        'Check that the latest Firestore rules are deployed.',
      );
    }
  }
}
