import 'dart:async';
import 'package:aarogyam/models/app_user.dart';
import 'package:aarogyam/services/auth_service.dart';
import 'package:aarogyam/services/notification_service.dart';
import 'package:aarogyam/services/user_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AppAuthProvider extends ChangeNotifier {
  AppAuthProvider({AuthService? authService, UserService? userService})
    : _authService = authService ?? AuthService(),
      _userService = userService ?? UserService() {
    _authService.authStateChanges().listen(_onAuthChanged);
  }

  final AuthService _authService;
  final UserService _userService;

  StreamSubscription<AppUser?>? _userSubscription;
  User? firebaseUser;
  AppUser? appUser;
  AppUser? _preFetchedUser;
  bool isLoading = true;
  String? authError;

  bool get isAuthenticated => firebaseUser != null;
  String? get currentRole => appUser?.role;

  Future<void> _onAuthChanged(User? user) async {
    _userSubscription?.cancel();
    
    if (user == null) {
      firebaseUser = null;
      appUser = null;
      _preFetchedUser = null;
      
      if (authError != "Your account has been temporarily blocked by the Hospital Administrator.\n\nPlease contact the Hospital Administration for further assistance.") {
        authError = null;
      }
      
      isLoading = false;
      notifyListeners();
      return;
    }

    debugPrint('[AUTH] Auth state changed for uid: ${user.uid}');
    firebaseUser = user;
    
    if (_preFetchedUser != null && _preFetchedUser!.uid == user.uid) {
      appUser = _preFetchedUser;
      isLoading = false;
      _preFetchedUser = null;
      notifyListeners();
    } else if (appUser != null && appUser!.uid == user.uid) {
      // EXACT FIX: Prevent secondary auth events from wiping the loaded profile!
      isLoading = false;
      notifyListeners();
    } else {
      appUser = null;
      isLoading = true;
      notifyListeners();
    }

    // EXACT FIX: Delay stream attachment to prevent Android SDK cache poisoning
    await Future.delayed(const Duration(milliseconds: 2500));

    // Ensure user hasn't changed during the delay
    if (firebaseUser?.uid != user.uid) return;

    _userSubscription = _userService.getUserStream(user.uid).listen(
      (updatedUser) {
        if (updatedUser != null) {
          debugPrint('[PROFILE] Profile updated via stream.');
          
          if (updatedUser.isBlocked) {
            authError = "Your account has been temporarily blocked by the Hospital Administrator.\n\nPlease contact the Hospital Administration for further assistance.";
            _authService.signOut();
            return;
          }

          appUser = updatedUser;
          isLoading = false;
          notifyListeners();
        } else {
          debugPrint('[PROFILE] Stream yielded null for uid: ${user.uid}');
        }
      },
      onError: (error) async {
        authError = error.toString();
        debugPrint('[PROFILE] Stream error: $error. Retrying stream connection...');
        // Increased delay to 3000ms to accommodate slow token sync on Android
        await Future.delayed(const Duration(milliseconds: 3000));
        
        // Re-attempt fetching user directly as a fallback
        await refreshUser();
        
        // Re-attach the stream so we still get live updates
        _userSubscription?.cancel();
        _userSubscription = _userService.getUserStream(user.uid).listen(
          (updatedUser) {
            if (updatedUser != null) {
              appUser = updatedUser;
              isLoading = false;
              notifyListeners();
            }
          },
          onError: (retryError) {
            debugPrint('[PROFILE] Stream retry error: $retryError. Giving up on stream.');
          },
        );
      },
    );
  }

  Future<void> refreshUser() async {
    if (firebaseUser == null) return;
    
    try {
      final refreshedUser = await _userService.getUser(firebaseUser!.uid);
      if (refreshedUser != null) {
        appUser = refreshedUser;
      }
    } catch (e) {
      authError = e.toString();
      debugPrint('[PROFILE] Error fetching user profile: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
    required String role,
    required String subRole,
  }) async {
    final user = await _authService.signUpWithEmail(
      fullName: fullName,
      email: email,
      password: password,
      role: role,
      subRole: subRole,
    );
    _preFetchedUser = user;
    appUser = user;
    isLoading = false;
    notifyListeners();
    
    // Log new account notification
    NotificationService().logNotification(
      title: 'New Account Created',
      message: 'New ${user.role} ${user.fullName} registered.',
      type: 'system',
    );
  }

  Future<void> signIn({
    required String email,
    required String password,
    required String expectedRole,
  }) async {
    final user = await _authService.signInWithEmail(
      email: email,
      password: password,
      expectedRole: expectedRole,
    );
    
    if (user.isBlocked) {
      await _authService.signOut();
      throw Exception('blocked_user');
    }

    _preFetchedUser = user;
    appUser = user;
    isLoading = false;
    notifyListeners();

    // Log login notification
    NotificationService().logNotification(
      title: 'User Logged In',
      message: '${user.role} ${user.fullName} logged in.',
      type: 'system',
    );
  }

  Future<void> signInWithGoogle({
    required String expectedRole,
    required String defaultSubRole,
  }) async {
    final user = await _authService.signInWithGoogle(
      expectedRole: expectedRole,
      defaultSubRole: defaultSubRole,
    );
    if (user != null) {
      _preFetchedUser = user;
      appUser = user;
      isLoading = false;
      notifyListeners();

      // Log login notification
      NotificationService().logNotification(
        title: 'User Logged In',
        message: '${user.role} ${user.fullName} logged in via Google.',
        type: 'system',
      );
    }
  }

  Future<void> forgotPassword(String email) {
    return _authService.sendPasswordResetEmail(email);
  }

  Future<void> signOut() {
    _preFetchedUser = null;
    return _authService.signOut();
  }

  void setError(String error) {
    authError = error;
    notifyListeners();
  }
}
