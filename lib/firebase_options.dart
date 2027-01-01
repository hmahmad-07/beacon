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
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for macos - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.windows:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for windows - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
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
    apiKey: 'AIzaSyAjewWOW2rn8lv8oa4w3vaGxoCpc-bAVGM',
    appId: '1:744026879062:web:fb94225b69042ad60bf7f7',
    messagingSenderId: '744026879062',
    projectId: 'beacon-8f765',
    authDomain: 'beacon-8f765.firebaseapp.com',
    storageBucket: 'beacon-8f765.firebasestorage.app',
    measurementId: 'G-Q27GFDQMMT',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBbf8aCXdk7coAoW8zcBpER_XC3-2BLIrI',
    appId: '1:744026879062:android:3517707b013eedb30bf7f7',
    messagingSenderId: '744026879062',
    projectId: 'beacon-8f765',
    storageBucket: 'beacon-8f765.firebasestorage.app',
  );
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDi-d5TuthKyqHgc-LjlorJnZjCV9MhQH4',
    appId: '1:744026879062:ios:907c3c99a24ece670bf7f7',
    messagingSenderId: '744026879062',
    projectId: 'beacon-8f765',
    storageBucket: 'beacon-8f765.firebasestorage.app',
    iosBundleId: 'com.erp.app.admin.parc',
  );
}
