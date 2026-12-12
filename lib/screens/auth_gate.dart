import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import 'choose_username_screen.dart';
import 'login_screen.dart';
import 'placeholder_screen.dart';

/// Decides the first screen: the home screen if someone is logged in,
/// otherwise the login screen. Because it watches AuthProvider, it switches
/// automatically after login, register or logout.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthProvider auth = context.watch<AuthProvider>();

    // Still checking whether Firebase remembered a login from last time.
    if (!auth.hasCheckedLogin) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (auth.isLoggedIn) {
      return const PlaceholderScreen();
    }
    // First Google login: signed in, but no username chosen yet.
    if (auth.needsUsername) {
      return const ChooseUsernameScreen();
    }
    return const LoginScreen();
  }
}
