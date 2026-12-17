import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/reminder_provider.dart';
import '../widgets/empty_state.dart';

/// Dashboard tab. For now: a greeting, the logout button and a menu with
/// "Send test reminder". Totals and recent loans come in task 5.4.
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

  /// Schedules a demo reminder that appears in about 10 seconds.
  Future<void> _sendTestReminder(BuildContext context) async {
    final String? error = await context
        .read<ReminderProvider>()
        .sendTestReminder();
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error ??
              'Test reminder scheduled. It will appear in about 10 seconds '
                  '(you can close the app).',
        ),
      ),
    );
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
          // The three-dot menu. Only one item for now.
          PopupMenuButton<String>(
            tooltip: 'More',
            onSelected: (String value) {
              if (value == 'test_reminder') _sendTestReminder(context);
            },
            itemBuilder: (_) => const [
              PopupMenuItem<String>(
                value: 'test_reminder',
                child: ListTile(
                  leading: Icon(Icons.alarm),
                  title: Text('Send test reminder'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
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
