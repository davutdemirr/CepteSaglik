import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';


class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'Web platformu için FirebaseOptions tanımlı değil.',
      );
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      default:
        return android;
    }
  }

  /// ANDROID Firebase Config
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyA2-JfEWGew8E4ipqJ8dVl2tqShq2fpXwQ',
    appId: '1:1076415426796:android:b23678caf103f0a4fb5c9',
    messagingSenderId: '1076415426796',
    projectId: 'ceptesaglik-c0061',
    storageBucket: 'ceptesaglik-c0061.firebasestorage.app',
  );
}
