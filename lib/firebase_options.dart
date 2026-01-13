import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Default Firebase options used across supported platforms.
/// Replace the placeholder values by running `flutterfire configure`
/// or by pasting your Firebase app credentials.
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
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        return linux;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAnhJvbzYCu0VxUqSG8hhf6oRITqTpRms4',
    appId: '1:111924293210:web:1553bc7cb43fb3dbd3f263',
    messagingSenderId: '111924293210',
    projectId: 'smartbar-4700',
    authDomain: 'smartbar-4700.firebaseapp.com',
    storageBucket: 'smartbar-4700.firebasestorage.app',
    measurementId: 'G-MR40WSR08S',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCTY1AnyImqeJKzmns8_8Yh2gi0gH4pELo',
    appId: '1:111924293210:android:d5449ab98f2b38d5d3f263',
    messagingSenderId: '111924293210',
    projectId: 'smartbar-4700',
    storageBucket: 'smartbar-4700.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCt_ooudAP-7AnSEoQLLTupnN_up9fnGXM',
    appId: '1:111924293210:ios:a0688c4894675ae0d3f263',
    messagingSenderId: '111924293210',
    projectId: 'smartbar-4700',
    storageBucket: 'smartbar-4700.firebasestorage.app',
    iosBundleId: 'com.example.smartBarApp',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyCt_ooudAP-7AnSEoQLLTupnN_up9fnGXM',
    appId: '1:111924293210:ios:a0688c4894675ae0d3f263',
    messagingSenderId: '111924293210',
    projectId: 'smartbar-4700',
    storageBucket: 'smartbar-4700.firebasestorage.app',
    iosBundleId: 'com.example.smartBarApp',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyAnhJvbzYCu0VxUqSG8hhf6oRITqTpRms4',
    appId: '1:111924293210:web:4e3d25fae0c6348fd3f263',
    messagingSenderId: '111924293210',
    projectId: 'smartbar-4700',
    authDomain: 'smartbar-4700.firebaseapp.com',
    storageBucket: 'smartbar-4700.firebasestorage.app',
    measurementId: 'G-5XN3MZETWG',
  );

  static const FirebaseOptions linux = FirebaseOptions(
    apiKey: 'YOUR_LINUX_API_KEY',
    appId: 'YOUR_LINUX_APP_ID',
    messagingSenderId: 'YOUR_LINUX_MESSAGING_SENDER_ID',
    projectId: 'YOUR_LINUX_PROJECT_ID',
    storageBucket: 'YOUR_LINUX_STORAGE_BUCKET',
  );
}