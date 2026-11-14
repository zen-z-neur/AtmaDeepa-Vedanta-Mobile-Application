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
        return android;
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDlC1u8zxMizxQ9A0tzDHxY7LkD7lrvzVk',
    appId: '1:157617432813:android:e0590e9cfc2ccce0bf44e4',
    messagingSenderId: '157617432813',
    projectId: 'atmadipa-1b2a1',
    storageBucket: 'atmadipa-1b2a1.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDlC1u8zxMizxQ9A0tzDHxY7LkD7lrvzVk',
    appId: '1:157617432813:ios:e0590e9cfc2ccce0bf44e4',
    messagingSenderId: '157617432813',
    projectId: 'atmadipa-1b2a1',
    storageBucket: 'atmadipa-1b2a1.firebasestorage.app',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDlC1u8zxMizxQ9A0tzDHxY7LkD7lrvzVk',
    appId: '1:157617432813:web:e0590e9cfc2ccce0bf44e4',
    messagingSenderId: '157617432813',
    projectId: 'atmadipa-1b2a1',
    storageBucket: 'atmadipa-1b2a1.firebasestorage.app',
  );
}
