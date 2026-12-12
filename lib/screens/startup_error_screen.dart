import 'package:material_ui/material_ui.dart';

import '../widgets/empty_state.dart';

/// Shown instead of the app when Firebase or Hive fails to start,
/// so the user sees a friendly message rather than a crash.
class StartupErrorScreen extends StatelessWidget {
  final String message;

  const StartupErrorScreen({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('LendBook')),
      body: EmptyState(icon: Icons.error_outline, message: message),
    );
  }
}
