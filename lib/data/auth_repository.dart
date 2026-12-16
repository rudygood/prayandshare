import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'firestore_paths.dart';

class AuthRepository {
  AuthRepository(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  Stream<User?> get userChanges => _auth.userChanges();

  Future<void> signIn(String email, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user != null) {
      await _ensureProfile(user);
    }
  }

  Future<void> register(String name, String email, String password) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) return;
    await user.sendEmailVerification();
    await user.updateDisplayName(name.trim());
    await _createProfile(user, name.trim());
  }

  Future<void> sendPasswordReset(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> resendVerification() async {
    await _auth.currentUser?.sendEmailVerification();
  }

  Future<bool> reloadAndCheckVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    // Force a fresh ID token: Firestore rules read email_verified
    // from the token, and reload() alone leaves the old unverified
    // claim cached — invite reads were denied for a verified user.
    await user.getIdToken(true);
    final refreshed = _auth.currentUser;
    final verified = refreshed?.emailVerified ?? false;
    if (verified && refreshed != null) {
      await _ensureProfile(refreshed);
    }
    return verified;
  }

  Future<void> signOut() => _auth.signOut();

  Future<void> deleteAccount(String password) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) return;
    final credential = EmailAuthProvider.credential(
      email: email,
      password: password,
    );
    await user.reauthenticateWithCredential(credential);
    await _db.collection(FirestorePaths.users).doc(user.uid).delete();
    try {
      await _db.collection(FirestorePaths.publicProfiles).doc(user.uid).delete();
    } catch (_) {}
    await user.delete();
  }

  /// Make sure the profile exists and the display name is captured and
  /// synced to the public profile. Repairs accounts created before name
  /// capture: an empty profile name is backfilled from the account's
  /// display name. If both are empty, the app asks for a name before
  /// letting the user in. Name sync failures never block sign-in.
  Future<void> _ensureProfile(User user) async {
    final ref = _db.collection(FirestorePaths.users).doc(user.uid);
    final snapshot = await ref.get();
    if (!snapshot.exists) {
      await _createProfile(user, user.displayName ?? '');
      return;
    }
    final profileName = snapshot.data()?['displayName'] as String? ?? '';
    final accountName = user.displayName ?? '';
    final bestName = profileName.isNotEmpty ? profileName : accountName;
    if (bestName.isEmpty) return;
    try {
      if (profileName.isEmpty) {
        await ref.set({
          'displayName': bestName,
          'modifiedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      await _writePublicProfile(user.uid, bestName);
    } catch (_) {
      // Healed at next sign-in.
    }
  }

  Future<void> _writePublicProfile(String uid, String displayName) async {
    final name = displayName.trim();
    if (name.isEmpty) return;
    try {
      await _db.collection(FirestorePaths.publicProfiles).doc(uid).set({
        'displayName': name,
        'modifiedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      // Healed at next sign-in.
    }
  }

  Future<void> _createProfile(User user, String displayName) async {
    await _db.collection(FirestorePaths.users).doc(user.uid).set({
      'displayName': displayName,
      'email': user.email ?? '',
      'dayPartTimes': {
        'morning': '7:00',
        'midday': '12:00',
        'evening': '18:00',
        'night': '21:00',
      },
      'notificationsEnabled': false,
      'commentFontSize': 16,
      'recencyThresholdHours': 48,
      'themeMode': 'system',
      'subscriptionState': 'none',
      'createdAt': FieldValue.serverTimestamp(),
      'modifiedAt': FieldValue.serverTimestamp(),
    });
    await _writePublicProfile(user.uid, displayName);
  }
}
