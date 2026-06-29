import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        return android;
      default:
        return windows;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBHcwnvl_1EArnlFdgi0KQ_6Ssl0x4M7wM',
    appId: '1:502000428859:web:4a8da2fc9c0b2b8b7a791e',
    messagingSenderId: '502000428859',
    projectId: 'aarogyam-66aa0',
    authDomain: 'aarogyam-66aa0.firebaseapp.com',
    storageBucket: 'aarogyam-66aa0.firebasestorage.app',
    measurementId: 'G-6XHG37Q6JK',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyANI7Xder_K8KO3WaTS-tH8kGdH6fy4c1Q',
    appId: '1:502000428859:android:92eaac8fa80ba9007a791e',
    messagingSenderId: '502000428859',
    projectId: 'aarogyam-66aa0',
    storageBucket: 'aarogyam-66aa0.firebasestorage.app',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyBHcwnvl_1EArnlFdgi0KQ_6Ssl0x4M7wM',
    appId: '1:502000428859:web:bd37b0debe2488c57a791e',
    messagingSenderId: '502000428859',
    projectId: 'aarogyam-66aa0',
    authDomain: 'aarogyam-66aa0.firebaseapp.com',
    storageBucket: 'aarogyam-66aa0.firebasestorage.app',
    measurementId: 'G-3MG7N6WZQ9',
  );

}