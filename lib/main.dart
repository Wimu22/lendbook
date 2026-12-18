import 'package:firebase_core/firebase_core.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/cash_provider.dart';
import 'providers/connectivity_provider.dart';
import 'providers/loan_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/reminder_provider.dart';
import 'screens/auth_gate.dart';
import 'screens/startup_error_screen.dart';
import 'services/cash_service.dart';
import 'services/reminder_service.dart';
import 'utils/app_theme.dart';

Future<void> main() async {
  // Required before using plugins (Firebase, Hive) before runApp.
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Connect to our Firebase project (settings come from flutterfire configure).
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    // Prepare Hive so the offline cash book can save data on the phone.
    await Hive.initFlutter();
    // Open the cash book box once here, so it is ready before any screen
    // needs it (Hive.box() only works on a box that is already open).
    await CashService.openBox();
  } catch (e) {
    // Don't crash: show a friendly message instead. AuthProvider is not
    // created here because it needs Firebase to be working.
    debugPrint('Startup error: $e');
    runApp(
      const LendBookApp(
        startupError:
            'Something went wrong while starting the app. '
            'Please close it and try again.',
      ),
    );
    return;
  }

  // Get local reminders ready. In its own try/catch: if this fails, the
  // app still works, only the reminders on this phone are missing.
  try {
    await ReminderService.init();
  } catch (e) {
    debugPrint('Could not set up reminders: $e');
  }

  runApp(
    // Put the providers above MaterialApp so every screen (including ones
    // opened with Navigator.push) can reach them.
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          // Create the provider and immediately check for a saved login.
          create: (_) => AuthProvider()..loadCurrentUser(),
        ),
        // CashProvider depends on AuthProvider: every time the login
        // changes, update() runs and tells CashProvider who is logged in,
        // so each user only sees their own cash book.
        ChangeNotifierProxyProvider<AuthProvider, CashProvider>(
          create: (_) => CashProvider(),
          update: (_, auth, cash) => cash!..setUser(auth.currentUser?.uid),
        ),
        // LoanProvider works the same way, but gets the whole user because
        // a new loan request also saves the borrower's username.
        ChangeNotifierProxyProvider<AuthProvider, LoanProvider>(
          create: (_) => LoanProvider(),
          update: (_, auth, loans) => loans!..setUser(auth.currentUser),
        ),
        // NotificationProvider also follows the login, so each user only
        // sees their own notifications.
        ChangeNotifierProxyProvider<AuthProvider, NotificationProvider>(
          create: (_) => NotificationProvider(),
          update: (_, auth, notifications) =>
              notifications!..setUser(auth.currentUser?.uid),
        ),
        // Knows if the phone is offline, for the OfflineBanner widget.
        ChangeNotifierProvider(create: (_) => ConnectivityProvider()),
        // Notification permission and the test reminder. It does not
        // depend on who is logged in, so a normal provider is enough.
        ChangeNotifierProvider(create: (_) => ReminderProvider()),
      ],
      child: const LendBookApp(),
    ),
  );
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
      home: startupError != null
          ? StartupErrorScreen(message: startupError!)
          : const AuthGate(),
    );
  }
}
