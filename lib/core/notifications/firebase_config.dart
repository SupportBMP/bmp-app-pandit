import 'dart:io';

import 'package:firebase_core/firebase_core.dart';

/// Android: Firebase project `bmp-customer-application`, shared with the
/// customer app so one service account sends pushes to both (values from
/// android/app/google-services.json).
/// iOS: still `bookmypooja-cf368` (GoogleService-Info.plist) until the iOS app
/// is registered in `bmp-customer-application` too.
class FirebaseConfig {
  FirebaseConfig._();

  static FirebaseOptions get current => Platform.isIOS ? ios : android;

  static const android = FirebaseOptions(
    apiKey: 'AIzaSyA5l_fvbQHXaJq-So1yFxkDwDlwy_3Q_zQ',
    appId: '1:369533108582:android:e512c5a72e7b5932fa48a7',
    messagingSenderId: '369533108582',
    projectId: 'bmp-customer-application',
    storageBucket: 'bmp-customer-application.firebasestorage.app',
  );

  static const ios = FirebaseOptions(
    apiKey: 'AIzaSyCAOJoaOHlTX7PU8ONHqPkrsVUyfbWWh4w',
    appId: '1:308360965121:ios:717cca27f2fd644b96e400',
    messagingSenderId: '308360965121',
    projectId: 'bookmypooja-cf368',
    storageBucket: 'bookmypooja-cf368.firebasestorage.app',
    iosBundleId: 'com.BookMyPoojaPandit',
  );
}
