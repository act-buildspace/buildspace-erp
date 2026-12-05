import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/auth/app_user.dart';
import '../domain/user_directory.dart';

/// Reads and updates `users` in Firestore. There is no server on the Spark
/// plan, so firestore.rules decide who may change a role (admin, never self).
/// Each change also writes an audit entry in the same batch.
class FirebaseUserDirectory implements UserDirectory {
  FirebaseUserDirectory({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _db = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  @override
  Stream<List<AppUser>> watchAll() => _db
      .collection('users')
      .snapshots()
      .map(
        (snap) => [
          for (final doc in snap.docs)
            AppUser(
              uid: doc.id,
              email: (doc.data()['email'] as String?) ?? '',
              name:
                  (doc.data()['name'] as String?) ??
                  (doc.data()['email'] as String?) ??
                  'Unknown',
              role: Role.parse(doc.data()['role']),
              active: (doc.data()['active'] as bool?) ?? true,
            ),
        ],
      );

  @override
  Future<void> setAccess(
    String uid, {
    required Role role,
    required bool active,
  }) async {
    final actor = _auth.currentUser?.uid;
    if (actor == null) {
      throw const UserDirectoryFailure('Sign in again to continue.');
    }
    if (actor == uid) {
      throw const UserDirectoryFailure(
        'You cannot change your own role or access.',
      );
    }
    final batch = _db.batch()
      ..update(_db.collection('users').doc(uid), {
        'role': role.name,
        'active': active,
      })
      ..set(_db.collection('auditLogs').doc(), {
        'action': 'user.access_changed',
        'actorUid': actor,
        'targetUid': uid,
        'role': role.name,
        'active': active,
        'at': FieldValue.serverTimestamp(),
      });
    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      throw UserDirectoryFailure(switch (e.code) {
        'permission-denied' => 'Only an admin can change access.',
        'unavailable' =>
          'You appear to be offline. Check your connection and try again.',
        _ => 'Could not save the change. Try again.',
      });
    }
  }
}
