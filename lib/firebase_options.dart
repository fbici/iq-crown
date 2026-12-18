import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.windows:
        return windows;
      default:
        return web;
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCFNtd914KGejReBYXIbJoY9gA--YtNPx0',
    appId: '1:503709796263:android:5c0cf1d9ffaf56131e9882',
    messagingSenderId: '503709796263',
    projectId: 'iq-arena-b7804',
    storageBucket: 'iq-arena-b7804.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCFNtd914KGejReBYXIbJoY9gA--YtNPx0',
    appId: '1:503709796263:ios:REPLACE_WITH_IOS_APP_ID',
    messagingSenderId: '503709796263',
    projectId: 'iq-arena-b7804',
    storageBucket: 'iq-arena-b7804.firebasestorage.app',
    iosBundleId: 'com.iqarena.app',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCFNtd914KGejReBYXIbJoY9gA--YtNPx0',
    appId: '1:503709796263:web:REPLACE_WITH_WEB_APP_ID',
    messagingSenderId: '503709796263',
    projectId: 'iq-arena-b7804',
    storageBucket: 'iq-arena-b7804.firebasestorage.app',
    authDomain: 'iq-arena-b7804.firebaseapp.com',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyCFNtd914KGejReBYXIbJoY9gA--YtNPx0',
    appId: '1:503709796263:web:REPLACE_WITH_WINDOWS_APP_ID',
    messagingSenderId: '503709796263',
    projectId: 'iq-arena-b7804',
    storageBucket: 'iq-arena-b7804.firebasestorage.app',
    authDomain: 'iq-arena-b7804.firebaseapp.com',
  );
}
