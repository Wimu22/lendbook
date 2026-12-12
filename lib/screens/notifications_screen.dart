import 'package:material_ui/material_ui.dart';

import '../widgets/empty_state.dart';

/// Notifications tab (loan updates and reminders). Placeholder until task 5.2.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: const EmptyState(
        icon: Icons.notifications_none,
        message: 'Your notifications will appear here.',
      ),
    );
  }
}
