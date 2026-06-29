import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AuthErrorHandler {
  static String getMessage(Object e) {
    if (e is RoleMismatchException) {
      return e.message;
    }
    if (e is EmailAlreadyExistsException) {
      return e.message;
    }
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'wrong-password':
        case 'user-not-found':
        case 'invalid-credential':
          return 'Invalid email or password.';
        case 'email-already-in-use':
          return 'An account with this email already exists.';
        case 'invalid-email':
          return 'Please enter a valid email address.';
        case 'weak-password':
          return 'Password must contain at least 8 characters.';
        case 'network-request-failed':
          return 'Please check your internet connection and try again.';
        default:
          return e.message ?? 'An unexpected authentication error occurred.';
      }
    }
    final errStr = e.toString().toLowerCase();
    if (errStr.contains('permission-denied') || errStr.contains('permission_denied') || errStr.contains('permission denied')) {
      return 'An unexpected error occurred. Please try again.';
    }
    if (errStr.contains('network') || errStr.contains('unable to connect') || errStr.contains('socketexception')) {
      return 'Please check your internet connection and try again.';
    }
    if (errStr.contains('wrong password') || errStr.contains('wrong-password') ||
        errStr.contains('user not found') || errStr.contains('user-not-found') || errStr.contains('no account found') ||
        errStr.contains('invalid-credential') || errStr.contains('invalid email or password')) {
      return 'Invalid email or password.';
    }
    if (errStr.contains('email already exists') || errStr.contains('email-already-in-use')) {
      return 'An account with this email already exists.';
    }
    if (errStr.contains('invalid email') || errStr.contains('invalid-email')) {
      return 'Please enter a valid email address.';
    }
    if (errStr.contains('weak password') || errStr.contains('weak-password')) {
      return 'Password must contain at least 8 characters.';
    }
    if (errStr.contains('blocked_user')) {
      return 'Your account has been temporarily blocked by the Hospital Administrator.\n\nPlease contact the Hospital Administration for further assistance.';
    }
    return e.toString();
  }

  static void showErrorDialog(BuildContext context, Object error) {
    final message = getMessage(error);
    final errStr = error.toString().toLowerCase();
    final msgStr = message.toLowerCase();

    // Determine the dialog title and icon based on error scenario
    String title = 'Login Failed';
    IconData icon = Icons.error_outline_rounded;
    Color iconColor = Colors.red;

    if (errStr.contains('blocked_user')) {
      title = 'Account Blocked';
      icon = Icons.block_rounded;
      iconColor = Colors.red;
    } else if (msgStr.contains('check your internet connection') ||
        errStr.contains('network') ||
        msgStr.contains('unable to connect')) {
      title = 'Connection Error';
      icon = Icons.wifi_off_rounded;
      iconColor = Colors.orange;
    } else if (error is RoleMismatchException) {
      title = 'Login Failed';
      icon = Icons.gpp_bad_rounded;
      iconColor = Colors.orange;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              icon,
              color: iconColor,
              size: 28,
            ),
            const SizedBox(width: 12),
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
        content: Text(
          message,
          style: const TextStyle(fontSize: 15, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'OK',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class RoleMismatchException implements Exception {
  final String message;
  const RoleMismatchException(this.message);
  @override
  String toString() => message;
}

class EmailAlreadyExistsException implements Exception {
  final String message;
  const EmailAlreadyExistsException(this.message);
  @override
  String toString() => message;
}
