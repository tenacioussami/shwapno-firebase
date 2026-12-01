import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

abstract final class FirebaseBootstrap {
  static const emulators = bool.fromEnvironment('USE_FIREBASE_EMULATORS');
  static const host = String.fromEnvironment(
    'FIREBASE_EMULATOR_HOST',
    defaultValue: 'localhost',
  );
  static Future<void> initialize() async {
    const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
    const webId = String.fromEnvironment('FIREBASE_WEB_APP_ID');
    const androidId = String.fromEnvironment('FIREBASE_ANDROID_APP_ID');
    if (projectId.isEmpty) {
      throw StateError(
        'Copy firebase_config.example.json to firebase_config.json and enter your Firebase project values.',
      );
    }
    final appId = kIsWeb ? webId : androidId;
    if (appId.isEmpty) {
      throw StateError(
        'Add the Firebase ${kIsWeb ? 'Web' : 'Android'} app ID to firebase_config.json.',
      );
    }
    await Firebase.initializeApp(
      options: FirebaseOptions(
        apiKey: const String.fromEnvironment('FIREBASE_API_KEY'),
        appId: appId,
        messagingSenderId: const String.fromEnvironment(
          'FIREBASE_MESSAGING_SENDER_ID',
        ),
        projectId: projectId,
        authDomain: const String.fromEnvironment('FIREBASE_AUTH_DOMAIN'),
        storageBucket: const String.fromEnvironment('FIREBASE_STORAGE_BUCKET'),
      ),
    );
    if (emulators) await FirebaseAuth.instance.useAuthEmulator(host, 9099);
  }
}
