import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:perdon_por_pasarme/app/app.dart';
import 'package:perdon_por_pasarme/app/injection.dart';
import 'package:perdon_por_pasarme/firebase_options.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final firebaseReady = await _initializeFirebaseSafely();
  final sharedPreferences = await SharedPreferences.getInstance();

  await configureDependencies(
    sharedPreferences: sharedPreferences,
    firebaseReady: firebaseReady,
  );

  runApp(const PerdonPorPasarmeApp());
}

Future<bool> _initializeFirebaseSafely() async {
  try {
    if (Firebase.apps.isNotEmpty) {
      return true;
    }
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    return true;
  } catch (_) {
    return false;
  }
}
