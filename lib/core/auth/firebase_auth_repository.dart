import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'app_user.dart';
import 'auth_repository.dart';
import 'desktop_google_sign_in.dart';

/// Firebase-backed auth. The role comes from `users/{uid}`, which clients can
/// only change through firestore.rules (admin only). Security rules, not this
/// client code, are what actually protect data.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  bool _googleReady = false;

  static bool get _isMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Stream<AppUser?> watchUser() {
    return _auth.authStateChanges().asyncExpand((user) {
      if (user == null) return Stream.value(null);
      return _db.collection('users').doc(user.uid).snapshots().asyncMap((
        snap,
      ) async {
        // Only trust "missing" once the server has answered.
        if (!snap.exists && !snap.metadata.isFromCache) {
          await _createProfile(user);
        }
        final data = snap.data();
        return AppUser(
          uid: user.uid,
          email: user.email ?? '',
          name: (data?['name'] as String?) ?? user.displayName ?? 'New user',
          photoUrl: user.photoURL,
          // No profile yet (first sign-in) counts as pending.
          role: Role.parse(data?['role']),
          active: (data?['active'] as bool?) ?? true,
        );
      });
    });
  }

  /// First sign-in: write the pending profile. The rules force `pending`
  /// (or `admin` for the bootstrap address), so this cannot grant access.
  /// Already-exists and offline errors are fine; the next snapshot retries.
  Future<void> _createProfile(User user) async {
    final email = (user.email ?? '').toLowerCase();
    try {
      await _db.collection('users').doc(user.uid).set({
        'email': email,
        'name': user.displayName ?? email,
        'role': _bootstrapAdminEmails.contains(email) && user.emailVerified
            ? 'admin'
            : 'pending',
        'active': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      debugPrint('Profile not created: ${e.code}');
    }
  }

  static const _bootstrapAdminEmails = {
    'shreekara090604@gmail.com',
    'adithya1489181@gmail.com',
  };

  @override
  Future<void> signInWithGoogle() async {
    if (!_isMobile) return _signInDesktop();
    try {
      if (!_googleReady) {
        await GoogleSignIn.instance.initialize();
        _googleReady = true;
      }
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw const AuthFailure('Google did not return a sign-in token.');
      }
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      await _auth.signInWithCredential(credential);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return;
      throw AuthFailure(
        'Google sign-in failed: ${e.description ?? e.code.name}',
      );
    } on FirebaseAuthException catch (e) {
      throw AuthFailure('Sign-in failed: ${e.message ?? e.code}');
    }
  }

  /// Windows: system browser + loopback (google_sign_in has no Windows support).
  Future<void> _signInDesktop() async {
    final tokens = await DesktopGoogleSignIn(
      clientId: DesktopGoogleSignIn.configuredClientId,
      clientSecret: DesktopGoogleSignIn.configuredClientSecret,
    ).signIn();
    if (tokens == null) return;
    try {
      await _auth.signInWithCredential(
        GoogleAuthProvider.credential(
          idToken: tokens.idToken,
          accessToken: tokens.accessToken,
        ),
      );
    } on FirebaseAuthException catch (e) {
      throw AuthFailure('Sign-in failed: ${e.message ?? e.code}');
    }
  }

  @override
  Future<void> signOut() async {
    if (_isMobile && _googleReady) {
      await GoogleSignIn.instance.signOut();
    }
    await _auth.signOut();
  }
}
