import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/loan.dart';
import '../providers/loan_provider.dart';
import '../utils/formatters.dart';
import '../widgets/loan_card.dart';

/// Shows one loan in full, with the actions the user is allowed to do
/// (PROJECT_PLAN.md section 6):
/// - lender + pending: Accept / Reject
/// - borrower + pending: Cancel request
class LoanDetailScreen extends StatefulWidget {
  // The loan that was tapped in the Loans list.
  final Loan loan;

  const LoanDetailScreen({super.key, required this.loan});

  @override
  State<LoanDetailScreen> createState() => _LoanDetailScreenState();
}

class _LoanDetailScreenState extends State<LoanDetailScreen> {
  /// Lender: accept or reject the request.
  Future<void> _answer(Loan loan, String newStatus) async {
    final LoanProvider provider = context.read<LoanProvider>();
    final bool ok = await provider.updateStatus(loan, newStatus);
    if (!mounted) return;

    final String message = ok
        ? (newStatus == Loan.accepted
              ? 'Loan request accepted.'
              : 'Loan request rejected.')
        : provider.errorMessage ?? 'Something went wrong. Please try again.';
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  /// Borrower: cancel (delete) the request, after asking to confirm.
  Future<void> _cancelRequest(Loan loan) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel request?'),
        content: const Text(
          'This deletes your loan request. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cancel request'),
          ),
        ],
      ),
    );
    // Closed the dialog with "Keep" or by tapping outside it.
    if (confirmed != true || !mounted) return;

    final LoanProvider provider = context.read<LoanProvider>();
    // Saved before the await: after we leave this screen, its context
    // can no longer be used, but the app's messenger still can.
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    final bool ok = await provider.deleteLoan(loan);
    if (!mounted) return;

    if (ok) {
      // The loan is gone, so go back to the Loans list and show the
      // message there.
      Navigator.pop(context);
      messenger.showSnackBar(
        const SnackBar(content: Text('Loan request cancelled.')),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ?? 'Something went wrong. Please try again.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // watch: rebuild when the provider reloads the loans after an action.
    final LoanProvider provider = context.watch<LoanProvider>();
    // Use the newest copy from the provider, so a new status shows at once.
    // If it is not in the list (e.g. still loading), use the tapped one.
    final Loan loan = provider.loanById(widget.loan.id) ?? widget.loan;
    final bool iAmLender = provider.isLender(loan);
    final String otherUsername = iAmLender
        ? loan.borrowerUsername
        : loan.lenderUsername;

    return Scaffold(
      appBar: AppBar(title: const Text('Loan Detail')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 10),
        children: [
          // Reuse the same card as the Loans list: amount, other person,
          // due date, status chip and progress. No onTap: we are already
          // on the detail screen.
          LoanCard(loan: loan, otherUsername: otherUsername),
          _buildInfoCard(loan, iAmLender, otherUsername),
          _buildActions(provider, loan, iAmLender, otherUsername),
        ],
      ),
    );
  }

  /// My role, the remaining amount, dates and the note.
  Widget _buildInfoCard(Loan loan, bool iAmLender, String otherUsername) {
    final ThemeData theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoRow(
              iAmLender ? Icons.call_made : Icons.call_received,
              iAmLender ? 'You lent to' : 'You borrowed from',
              '@$otherUsername',
            ),
            _buildInfoRow(
              Icons.payments_outlined,
              'Amount',
              Formatters.currency(loan.amount),
            ),
            _buildInfoRow(
              Icons.account_balance_wallet_outlined,
              'Remaining',
              Formatters.currency(loan.remainingAmount),
            ),
            _buildInfoRow(
              Icons.event_outlined,
              'Due date',
              Formatters.date(loan.dueDate),
            ),
            _buildInfoRow(
              Icons.schedule,
              'Requested on',
              Formatters.date(loan.createdAt),
            ),
            const Divider(height: 24),
            Text('Note', style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            Text(
              loan.note.isEmpty ? 'No note' : loan.note,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: loan.note.isEmpty
                    ? theme.colorScheme.onSurfaceVariant
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// One "icon  label ........ value" line in the info card.
  Widget _buildInfoRow(IconData icon, String label, String value) {
    final ThemeData theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The buttons I am allowed to use, which depend on my role and the
  /// loan's status (section 6). Other cases show a short explanation.
  Widget _buildActions(
    LoanProvider provider,
    Loan loan,
    bool iAmLender,
    String otherUsername,
  ) {
    final ThemeData theme = Theme.of(context);
    // While an action runs, the buttons are disabled (onPressed: null) so
    // the user can't tap twice.
    final bool busy = provider.isBusy;

    final List<Widget> children = [];

    if (loan.status == Loan.pending && iAmLender) {
      children.add(
        Text(
          '@$otherUsername asked to borrow '
          '${Formatters.currency(loan.amount)} from you.',
          style: theme.textTheme.bodyMedium,
        ),
      );
      children.add(const SizedBox(height: 12));
      children.add(
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: busy ? null : () => _answer(loan, Loan.rejected),
                icon: const Icon(Icons.close),
                label: const Text('Reject'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: busy ? null : () => _answer(loan, Loan.accepted),
                icon: const Icon(Icons.check),
                label: const Text('Accept'),
              ),
            ),
          ],
        ),
      );
    } else if (loan.status == Loan.pending) {
      children.add(
        Text(
          'Waiting for @$otherUsername to accept your request.',
          style: theme.textTheme.bodyMedium,
        ),
      );
      children.add(const SizedBox(height: 12));
      children.add(
        OutlinedButton.icon(
          onPressed: busy ? null : () => _cancelRequest(loan),
          icon: const Icon(Icons.delete_outline),
          label: const Text('Cancel request'),
        ),
      );
    } else if (loan.status == Loan.rejected) {
      children.add(
        Text(
          iAmLender
              ? 'You rejected this request.'
              : '@$otherUsername rejected this request.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }
    // Accepted and paid loans have no buttons yet: payments come in
    // task 4.3 and "Mark as paid" in task 4.4.

    if (busy) {
      children.add(
        const Padding(
          padding: EdgeInsets.only(top: 16),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (children.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}
