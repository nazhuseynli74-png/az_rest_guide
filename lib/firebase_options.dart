import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  DefaultFirebaseOptions._();

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
        return ios;
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        return desktop;
      default:
        throw UnsupportedError('DefaultFirebaseOptions are not supported for '
            'this platform.');
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDBrWyH6iOwDFabonT5a2Oyunb2BAO7mg8',
    appId: '1:271729728864:web:786b3a692c57da2a5b9205',
    messagingSenderId: '271729728864',
    projectId: 'azrestguide',
    authDomain: 'azrestguide.firebaseapp.com',
    storageBucket: 'azrestguide.firebasestorage.app',
    measurementId: 'G-Z2FR9ZQLKN',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCmzDXxAKLP2mNRA11zgXfN5BM-ps06Pt4',
    appId: '1:271729728864:android:c9c9243a7c311dfe5b9205',
    messagingSenderId: '271729728864',
    projectId: 'azrestguide',
    storageBucket: 'azrestguide.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDqvSILsYYxCrLeI-_f0pNMIE2iYMerlhE',
    appId: '1:271729728864:ios:0c4252e8bf0fc0ef5b9205',
    messagingSenderId: '271729728864',
    projectId: 'azrestguide',
    storageBucket: 'azrestguide.firebasestorage.app',
    iosBundleId: 'com.example.azRestGuide',
    iosClientId:
        '271729728864-cnmnmb3fhfnu16sqn9s3abibhnv964ks.apps.googleusercontent.com',
  );

  static const FirebaseOptions desktop = FirebaseOptions(
    apiKey: 'AIzaSyDBrWyH6iOwDFabonT5a2Oyunb2BAO7mg8',
    appId: '1:271729728864:web:786b3a692c57da2a5b9205',
    messagingSenderId: '271729728864',
    projectId: 'azrestguide',
    authDomain: 'azrestguide.firebaseapp.com',
    storageBucket: 'azrestguide.firebasestorage.app',
    measurementId: 'G-Z2FR9ZQLKN',
  );
}
