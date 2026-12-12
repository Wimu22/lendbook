import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../widgets/empty_state.dart';

/// Dashboard tab. For now: a greeting and the logout button.
/// Totals and recent loans come in task 5.4.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  Future<void> _confirmLogout(BuildContext context) async {
    // Ask first, so a mis-tap doesn't log the user out.
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to log in again to see your loans.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    final AuthProvider auth = context.read<AuthProvider>();
    final bool success = await auth.logout();

    if (!success && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.errorMessage ?? 'Could not log out.')),
      );
    }
    // On success AuthGate shows the Login screen automatically.
  }

  @override
  Widget build(BuildContext context) {
    final String name =
        context.watch<AuthProvider>().currentUser?.displayName ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: () => _confirmLogout(context),
          ),
        ],
      ),
      body: EmptyState(
        icon: Icons.dashboard_outlined,
        message: 'Hello $name!\nYour summary will appear here.',
      ),
    );
  }
}
