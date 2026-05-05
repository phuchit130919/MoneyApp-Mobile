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
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyC1xsBPbWgy1c1pkAKy2VUNGLUxS_nhG3o',
    appId: '1:564942787514:web:49160677dcdc1670620383',
    messagingSenderId: '564942787514',
    projectId: 'project-csc452-b3a46',
    authDomain: 'project-csc452-b3a46.firebaseapp.com',
    storageBucket: 'project-csc452-b3a46.firebasestorage.app',
    measurementId: 'G-EEFGW474S4',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDxfxA8I3AzsPNXRpkzV47ng2hXvdZ-pNY',
    appId: '1:564942787514:android:0095938adc2cc350620383',
    messagingSenderId: '564942787514',
    projectId: 'project-csc452-b3a46',
    storageBucket: 'project-csc452-b3a46.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyB57kdgzWArHiZ-6bVzqGFZEHolVtHQnbM',
    appId: '1:564942787514:ios:8b7c968ba596d708620383',
    messagingSenderId: '564942787514',
    projectId: 'project-csc452-b3a46',
    storageBucket: 'project-csc452-b3a46.firebasestorage.app',
    iosBundleId: 'com.example.moneyApp',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyB57kdgzWArHiZ-6bVzqGFZEHolVtHQnbM',
    appId: '1:564942787514:ios:8b7c968ba596d708620383',
    messagingSenderId: '564942787514',
    projectId: 'project-csc452-b3a46',
    storageBucket: 'project-csc452-b3a46.firebasestorage.app',
    iosBundleId: 'com.example.moneyApp',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyC1xsBPbWgy1c1pkAKy2VUNGLUxS_nhG3o',
    appId: '1:564942787514:web:043a0efc440130a3620383',
    messagingSenderId: '564942787514',
    projectId: 'project-csc452-b3a46',
    authDomain: 'project-csc452-b3a46.firebaseapp.com',
    storageBucket: 'project-csc452-b3a46.firebasestorage.app',
    measurementId: 'G-50WNWTYP38',
  );
}
