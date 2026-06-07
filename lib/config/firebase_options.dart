// Generated from real Firebase project: mediconnect-b5e4c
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
      case TargetPlatform.macOS:
        return macos;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not configured for this platform.',
        );
    }
  }

  // ── Web ───────────────────────────────────────────────────────
  // Web app not required for mobile-only release; reuse Android key as fallback
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDlKwcB6d3wYlfhtWamh774SpECNuSZpjE',
    appId: '1:808069107075:web:placeholder',
    messagingSenderId: '808069107075',
    projectId: 'mediconnect-b5e4c',
    authDomain: 'mediconnect-b5e4c.firebaseapp.com',
    storageBucket: 'mediconnect-b5e4c.firebasestorage.app',
  );

  // ── Android ─────────────────────────────────────────────────
  // Source: google-services.json → client[0] (com.inu.worldcup)
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDlKwcB6d3wYlfhtWamh774SpECNuSZpjE',
    appId: '1:808069107075:android:385b675b49cbb87a2d3ab6',
    messagingSenderId: '808069107075',
    projectId: 'mediconnect-b5e4c',
    storageBucket: 'mediconnect-b5e4c.firebasestorage.app',
  );

  // ── iOS ───────────────────────────────────────────────────────
  // Source: GoogleService-Info.plist
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBK-QYh61YCPOj9KTkx4PtzYXI0JUDsAYU',
    appId: '1:808069107075:ios:17be65c12e28b8e32d3ab6',
    messagingSenderId: '808069107075',
    projectId: 'mediconnect-b5e4c',
    storageBucket: 'mediconnect-b5e4c.firebasestorage.app',
    iosBundleId: 'com.inu.worldcup',
    iosClientId:
        '808069107075-pf8op0aphparguofrm19uv0ul37bb9j3.apps.googleusercontent.com',
  );

  // ── macOS ─────────────────────────────────────────────────────
  // Same as iOS — uses same GoogleService-Info.plist
  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyBK-QYh61YCPOj9KTkx4PtzYXI0JUDsAYU',
    appId: '1:808069107075:ios:17be65c12e28b8e32d3ab6',
    messagingSenderId: '808069107075',
    projectId: 'mediconnect-b5e4c',
    storageBucket: 'mediconnect-b5e4c.firebasestorage.app',
    iosBundleId: 'com.inu.worldcup',
    iosClientId:
        '808069107075-pf8op0aphparguofrm19uv0ul37bb9j3.apps.googleusercontent.com',
  );
}
