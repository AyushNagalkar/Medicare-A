import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default Firebase options for this app.
///
/// Generated-style file added manually to provide web options required by
/// firebase_core_web.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for iOS - run flutterfire configure.',
        );
      case TargetPlatform.macOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for macOS - run flutterfire configure.',
        );
      case TargetPlatform.windows:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for Windows - run flutterfire configure.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for Linux - run flutterfire configure.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDDja7kwLYDby31agYCvf-l_Qu2xgV-P9E',
    appId: '1:189759224181:android:70d74a594cb77a6041fb3c',
    messagingSenderId: '189759224181',
    projectId: 'hackathonproject-fbf26',
    authDomain: 'hackathonproject-fbf26.firebaseapp.com',
    storageBucket: 'hackathonproject-fbf26.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDDja7kwLYDby31agYCvf-l_Qu2xgV-P9E',
    appId: '1:189759224181:android:70d74a594cb77a6041fb3c',
    messagingSenderId: '189759224181',
    projectId: 'hackathonproject-fbf26',
    storageBucket: 'hackathonproject-fbf26.firebasestorage.app',
  );
}