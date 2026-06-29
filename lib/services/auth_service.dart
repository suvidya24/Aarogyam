import 'package:aarogyam/models/app_user.dart';
import 'package:aarogyam/services/user_service.dart';
import 'package:aarogyam/utils/auth_error_handler.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';

class AuthService {
  AuthService({
    FirebaseAuth? firebaseAuth,
    GoogleSignIn? googleSignIn,
    UserService? userService,
  })  : _auth = firebaseAuth ?? FirebaseAuth.instance,
        _googleSignIn = googleSignIn ?? GoogleSignIn(),
        _userService = userService ?? UserService();

  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn;
  final UserService _userService;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  Future<AppUser> signUpWithEmail({
    required String fullName,
    required String email,
    required String password,
    required String role,
    required String subRole,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await cred.user?.updateDisplayName(fullName);
    await _userService.createOrUpdateUser(
      uid: cred.user!.uid,
      fullName: fullName,
      email: email,
      role: role,
      subRole: subRole,
      profileImage: cred.user?.photoURL,
    );
    
    debugPrint('[PROFILE CREATE] Validating profile for ${cred.user!.uid}');
    final freshUser = await _userService.getUser(cred.user!.uid);
    if (freshUser != null) {
      debugPrint('[PROFILE FOUND] Profile verified immediately after creation.');
      return freshUser;
    } else {
      debugPrint('[PROFILE FAILURE] Profile not found after creation.');
      throw FirebaseAuthException(code: 'user-not-found', message: 'Profile not created successfully.');
    }
  }

  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
    required String expectedRole,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(email: email, password: password);
    final uid = cred.user?.uid;
    if (uid == null) {
      throw FirebaseAuthException(code: 'user-not-found', message: 'Invalid email or password.');
    }

    // RETRY LOGIC: Wait for native Firestore token synchronization on Android
    AppUser? freshUser;
    int retries = 4;
    while (retries > 0) {
      try {
        freshUser = await _userService.getUser(uid);
        break; // Success, token synced!
      } catch (e) {
        if (e.toString().contains('permission-denied')) {
          retries--;
          if (retries == 0) rethrow;
          await Future.delayed(const Duration(milliseconds: 1000));
        } else {
          rethrow;
        }
      }
    }

    if (freshUser == null) {
      await signOut();
      throw FirebaseAuthException(code: 'user-not-found', message: 'User profile not found.');
    }

    if (freshUser.role != expectedRole) {
      await signOut();
      throw const RoleMismatchException('This account cannot access this portal.');
    }
    
    return freshUser;
  }

  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<AppUser?> signInWithGoogle({
    required String expectedRole,
    required String defaultSubRole,
  }) async {
    final account = await _googleSignIn.signIn();
    if (account == null) return null;

    final auth = await account.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: auth.accessToken,
      idToken: auth.idToken,
    );
    final userCredential = await _auth.signInWithCredential(credential);
    final user = userCredential.user;
    if (user == null) return null;

    var appUser = await _userService.getUser(user.uid);
    if (appUser == null) {
      await _userService.createOrUpdateUser(
        uid: user.uid,
        fullName: user.displayName ?? 'Aarogyam User',
        email: user.email ?? '',
        role: expectedRole,
        subRole: defaultSubRole,
        profileImage: user.photoURL,
      );
      appUser = await _userService.getUser(user.uid);
    }

    if (appUser != null && appUser.role != expectedRole) {
      await signOut();
      throw const RoleMismatchException('This account cannot access this portal.');
    }
    
    return appUser;
  }

  Future<void> signOut() async {
    await Future.wait([_auth.signOut(), _googleSignIn.signOut()]);
  }
}
