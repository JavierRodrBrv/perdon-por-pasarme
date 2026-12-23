import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Default [FirebaseOptions] for Perdón por pasarme (`perdon-por-pasarme-jrb`).
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'Perdón por pasarme solo soporta Android en esta versión.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'Perdón por pasarme solo soporta Android en esta versión.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBQZTOYiT4zYlGIOOTdIshnrLESIgUrOa0',
    appId: '1:728209433232:android:0f4e0467b41afe9060ee15',
    messagingSenderId: '728209433232',
    projectId: 'perdon-por-pasarme-jrb',
    storageBucket: 'perdon-por-pasarme-jrb.firebasestorage.app',
  );
}
