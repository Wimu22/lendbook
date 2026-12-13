import 'package:material_ui/material_ui.dart';

import '../widgets/empty_state.dart';

/// Form to add or edit a cash entry. Placeholder until task 2.4.
class CashEntryFormScreen extends StatelessWidget {
  const CashEntryFormScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Entry')),
      body: const EmptyState(
        icon: Icons.edit_note,
        message: 'The add entry form will appear here.',
      ),
    );
  }
}
