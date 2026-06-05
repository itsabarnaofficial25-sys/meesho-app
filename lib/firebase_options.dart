// lib/firebase_options.dart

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
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  // ✅ USE YOUR NEW PROJECT DETAILS (meesho-app-7872e)
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: "AIzaSyAf9Yol8y9bNJq1nC1HgAWnT0p1qsuS4a4",
    authDomain: "meesho-app-7872e.firebaseapp.com",
    projectId: "meesho-app-7872e",
    storageBucket: "meesho-app-7872e.firebasestorage.app",
    messagingSenderId: "1020219582708",
    appId: "1:1020219582708:web:67d9e2ffcdc457459696a1",
    measurementId: "G-NC4NEF56Y2",
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: "AIzaSyAf9Yol8y9bNJq1nC1HgAWnT0p1qsuS4a4",
    authDomain: "meesho-app-7872e.firebaseapp.com",
    projectId: "meesho-app-7872e",
    storageBucket: "meesho-app-7872e.firebasestorage.app",
    messagingSenderId: "1020219582708",
    appId: "1:1020219582708:android:YOUR_ANDROID_APP_ID", // Update after Android registration
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: "AIzaSyAf9Yol8y9bNJq1nC1HgAWnT0p1qsuS4a4",
    authDomain: "meesho-app-7872e.firebaseapp.com",
    projectId: "meesho-app-7872e",
    storageBucket: "meesho-app-7872e.firebasestorage.app",
    messagingSenderId: "1020219582708",
    appId: "1:1020219582708:ios:YOUR_IOS_APP_ID",
  );
}