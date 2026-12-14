import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/loan_provider.dart';
import '../widgets/empty_state.dart';
import 'new_loan_request_screen.dart';

/// Loans tab ("I Lent" / "I Borrowed"). The list is built in task 3.4;
/// for now it has the + button that opens the New Loan Request screen.
class LoansScreen extends StatelessWidget {
  const LoansScreen({super.key});

  /// Opens the request form. When it comes back with `true` (a request was
  /// sent), reloads the loans from Firestore and confirms with a SnackBar.
  Future<void> _openNewRequest(BuildContext context) async {
    final bool? sent = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const NewLoanRequestScreen()),
    );

    // The tab may have been closed (e.g. logout) while the form was open.
    if (sent != true || !context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Loan request sent.')),
    );
    await context.read<LoanProvider>().loadMyLoans();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Loans')),
      body: const EmptyState(
        icon: Icons.handshake_outlined,
        message: 'Your loans will appear here.',
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'New loan request',
        onPressed: () => _openNewRequest(context),
        child: const Icon(Icons.add),
      ),
    );
  }
}
