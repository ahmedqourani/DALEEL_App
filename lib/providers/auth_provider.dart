import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/session_streams.dart';

enum AuthStatus { unknown, signedOut, signedIn }

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;

  AuthProvider(this._authService) {
    _sub = _authService.authStateChanges.listen(_onAuthChanged);
  }

  AuthStatus status = AuthStatus.unknown;
  AppUser? profile;
  bool busy = false;
  String? error;

  StreamSubscription<User?>? _sub;
  StreamSubscription<AppUser?>? _profileSub;

  void _onAuthChanged(User? user) {
    SessionStreams.instance.activate(user?.uid);
    if (user == null) {
      status = AuthStatus.signedOut;
      profile = null;
      _profileSub?.cancel();
    } else {
      profile = null;
      status = AuthStatus.signedIn;
      _profileSub?.cancel();
      _profileSub = _authService.watchCurrentProfile().listen((p) {
        if (uid != user.uid) return;
        profile = p;
        notifyListeners();
      });
    }
    notifyListeners();
  }

  String? get uid => _authService.currentUser?.uid;

  Future<bool> _run(Future<void> Function() action) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on FirebaseAuthException catch (e) {
      error = e.message ?? 'Authentication failed';
      return false;
    } catch (e) {
      error = e.toString();
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> signIn(String email, String password) => _run(
    () => _authService.signInWithEmail(email: email, password: password),
  );

  Future<bool> signUp(String name, String email, String password) => _run(
    () => _authService.signUpWithEmail(
      name: name,
      email: email,
      password: password,
    ),
  );

  Future<bool> signInWithGoogle(String serverClientId) =>
      _run(() => _authService.signInWithGoogle(serverClientId: serverClientId));

  Future<bool> sendPasswordReset(String email) =>
      _run(() => _authService.sendPasswordReset(email));

  Future<void> signOut() => _authService.signOut();

  @override
  void dispose() {
    _sub?.cancel();
    _profileSub?.cancel();
    super.dispose();
  }
}
