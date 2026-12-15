import 'package:material_ui/material_ui.dart';

import '../models/loan.dart';
import '../widgets/empty_state.dart';

/// Shows one loan in full. Placeholder until task 4.2, which adds the
/// amounts, payment history and the accept / reject / cancel buttons.
class LoanDetailScreen extends StatelessWidget {
  // The loan that was tapped. Not shown yet, but passed in now so the
  // Loans list does not need to change again in task 4.2.
  final Loan loan;

  const LoanDetailScreen({super.key, required this.loan});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Loan Detail')),
      body: const EmptyState(
        icon: Icons.receipt_long_outlined,
        message: 'Loan details will appear here.',
      ),
    );
  }
}
