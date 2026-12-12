import 'package:material_ui/material_ui.dart';

import '../widgets/empty_state.dart';

/// Loans tab ("I Lent" / "I Borrowed"). Placeholder until task 3.4.
class LoansScreen extends StatelessWidget {
  const LoansScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Loans')),
      body: const EmptyState(
        icon: Icons.handshake_outlined,
        message: 'Your loans will appear here.',
      ),
    );
  }
}
