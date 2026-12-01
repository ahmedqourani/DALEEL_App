import 'session_streams.dart';
import 'notification_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/app_user.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<AppUser> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await cred.user!.updateDisplayName(name.trim());

    final user = AppUser(
      id: cred.user!.uid,
      name: name.trim(),
      email: email.trim(),
    );
    await _db.collection('users').doc(user.id).set({
      ...user.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return user;
  }

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> signInWithGoogle({required String serverClientId}) async {
    await GoogleSignIn.instance.initialize(serverClientId: serverClientId);
    final account = await GoogleSignIn.instance.authenticate();

    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw Exception('Google did not return an ID token.');
    }
    final credential = GoogleAuthProvider.credential(idToken: idToken);
    final cred = await _auth.signInWithCredential(credential);

    final doc = await _db.collection('users').doc(cred.user!.uid).get();
    if (!doc.exists) {
      final user = AppUser(
        id: cred.user!.uid,
        name: cred.user!.displayName ?? '',
        email: cred.user!.email ?? '',
        photoUrl: cred.user!.photoURL ?? '',
      );
      await _db.collection('users').doc(user.id).set({
        ...user.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> signOut() async {
    await NotificationService.instance.stop();
    await SessionStreams.instance.stop();
    try {
      await _auth.signOut();
    } catch (_) {
      SessionStreams.instance.activate(_auth.currentUser?.uid);
      rethrow;
    }
    // Google cleanup must not block Firebase logout.
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Nothing to clear.
    }
  }

  Stream<AppUser?> watchCurrentProfile() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return SessionStreams.value(null);
    return SessionStreams.instance
        .bind(() => _db.collection('users').doc(uid).snapshots())
        .map((doc) => doc.exists ? AppUser.fromDoc(doc) : null);
  }
}
