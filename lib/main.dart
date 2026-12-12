import 'package:firebase_core/firebase_core.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'firebase_options.dart';
import 'screens/placeholder_screen.dart';
import 'utils/app_theme.dart';

Future<void> main() async {
  // Required before using plugins (Firebase, Hive) before runApp.
  WidgetsFlutterBinding.ensureInitialized();

  String? startupError;
  try {
    // Connect to our Firebase project (settings come from flutterfire configure).
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    // Prepare Hive so the offline cash book can save data on the phone.
    await Hive.initFlutter();
  } catch (e) {
    // Don't crash: show a friendly message instead.
    debugPrint('Startup error: $e');
    startupError = 'Something went wrong while starting the app. '
        'Please close it and try again.';
  }

  runApp(LendBookApp(startupError: startupError));
}

/// The root widget: applies the app theme and picks the first screen.
class LendBookApp extends StatelessWidget {
  final String? startupError;

  const LendBookApp({super.key, this.startupError});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LendBook',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: PlaceholderScreen(errorMessage: startupError),
    );
  }
}
