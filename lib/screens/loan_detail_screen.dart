import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/loan.dart';
import '../models/payment.dart';
import '../providers/loan_provider.dart';
import '../utils/formatters.dart';
import '../widgets/add_payment_dialog.dart';
import '../widgets/loan_card.dart';
import '../widgets/offline_banner.dart';
import '../widgets/payment_tile.dart';

/// Shows one loan in full, with the actions the user is allowed to do
/// (PROJECT_PLAN.md section 6):
/// - lender + pending: Accept / Reject
/// - borrower + pending: Cancel request
/// - borrower + accepted: Add payment, delete own unconfirmed payment
/// - lender + accepted: Confirm payment, Send reminder, and Mark as Paid
///   when fully paid
class LoanDetailScreen extends StatefulWidget {
  // The loan that was tapped in the Loans list.
  final Loan loan;

  const LoanDetailScreen({super.key, required this.loan});

  @override
  State<LoanDetailScreen> createState() => _LoanDetailScreenState();
}

class _LoanDetailScreenState extends State<LoanDetailScreen> {
  @override
  void initState() {
    super.initState();
    // Load the payments after the first frame (loading straight away
    // would call notifyListeners() during a build, which is not allowed).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<LoanProvider>().loadPayments(widget.loan.id);
    });
  }

  /// Pull to refresh: read the loan and its payments again.
  Future<void> _refresh() async {
    final LoanProvider provider = context.read<LoanProvider>();
    await provider.loadMyLoans();
    await provider.loadPayments(widget.loan.id);
    if (!mounted) return;
    // Tell the user if the old data on the screen could not be updated.
    final String? error =
        provider.loadErrorMessage ?? provider.paymentsErrorMessage;
    if (error != null) _showMessage(error);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  /// The error from the provider, or a general message if there is none.
  String _errorText(LoanProvider provider) {
    return provider.errorMessage ?? 'Something went wrong. Please try again.';
  }

  /// Lender: accept or reject the request.
  Future<void> _answer(Loan loan, String newStatus) async {
    final LoanProvider provider = context.read<LoanProvider>();
    final bool ok = await provider.updateStatus(loan, newStatus);
    if (!mounted) return;

    final String message = ok
        ? (newStatus == Loan.accepted
              ? 'Loan request accepted.'
              : 'Loan request rejected.')
        : _errorText(provider);
    _showMessage(message);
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

  /// Borrower: open the Add payment dialog. [maxAmount] is how much is
  /// still left to pay.
  Future<void> _addPayment(Loan loan, double maxAmount) async {
    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (_) => AddPaymentDialog(loan: loan, maxAmount: maxAmount),
    );
    if (saved == true && mounted) {
      _showMessage('Payment added. Waiting for the lender to confirm it.');
    }
  }

  /// Borrower: delete one of their unconfirmed payments.
  Future<void> _deletePayment(Loan loan, Payment payment) async {
    final LoanProvider provider = context.read<LoanProvider>();
    final bool ok = await provider.deletePayment(loan, payment);
    if (!mounted) return;
    _showMessage(ok ? 'Payment deleted.' : _errorText(provider));
  }

  /// Lender: confirm a payment, after asking. Confirming can't be undone
  /// because it adds the amount to paidAmount.
  Future<void> _confirmPayment(Loan loan, Payment payment) async {
    final bool? sure = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm payment?'),
        content: Text(
          'Confirm that you received ${Formatters.currency(payment.amount)} '
          'on ${Formatters.date(payment.date)}. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Not yet'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;

    final LoanProvider provider = context.read<LoanProvider>();
    final bool ok = await provider.confirmPayment(loan, payment);
    if (!mounted) return;
    _showMessage(ok ? 'Payment confirmed.' : _errorText(provider));
  }

  /// Lender: mark the loan as paid, after asking. This closes the loan.
  Future<void> _markAsPaid(Loan loan) async {
    final bool? sure = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Mark as paid?'),
        content: Text(
          'This closes the loan of ${Formatters.currency(loan.amount)}. '
          'No more payments can be added. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Not yet'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Mark as Paid'),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;

    final LoanProvider provider = context.read<LoanProvider>();
    final bool ok = await provider.markAsPaid(loan);
    if (!mounted) return;
    _showMessage(ok ? 'Loan marked as paid.' : _errorText(provider));
  }

  /// Lender: send the borrower a reminder notification.
  Future<void> _sendReminder(Loan loan, String otherUsername) async {
    final LoanProvider provider = context.read<LoanProvider>();
    final bool ok = await provider.sendReminder(loan);
    if (!mounted) return;
    _showMessage(
      ok ? 'Reminder sent to @$otherUsername.' : _errorText(provider),
    );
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

    // Only accepted (and later paid) loans can have payments.
    final bool hasPayments =
        loan.status == Loan.accepted || loan.status == Loan.paid;

    return Scaffold(
      appBar: AppBar(title: const Text('Loan Detail')),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(vertical: 10),
                children: [
                  // Reuse the same card as the Loans list: amount, other person,
                  // due date, status chip and progress. No onTap: we are already
                  // on the detail screen.
                  LoanCard(loan: loan, otherUsername: otherUsername),
                  _buildInfoCard(provider, loan, iAmLender, otherUsername),
                  _buildActions(provider, loan, iAmLender, otherUsername),
                  if (hasPayments) _buildPayments(provider, loan, iAmLender),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// My role, the amounts, dates and the note.
  Widget _buildInfoCard(
    LoanProvider provider,
    Loan loan,
    bool iAmLender,
    String otherUsername,
  ) {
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
              Icons.check_circle_outline,
              'Paid (confirmed)',
              Formatters.currency(loan.paidAmount),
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
            const SizedBox(height: 8),
            _buildRemainingBox(provider, loan),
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

  /// The remaining amount, shown big so it is easy to see. Payments that
  /// are still waiting for confirmation are shown under it, because they
  /// are not taken off the remaining amount until the lender confirms.
  Widget _buildRemainingBox(LoanProvider provider, Loan loan) {
    final ThemeData theme = Theme.of(context);
    final double waiting = provider.unconfirmedTotal(loan.id);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Remaining', style: theme.textTheme.labelLarge),
          const SizedBox(height: 2),
          Text(
            Formatters.currency(loan.remainingAmount),
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          if (waiting > 0) ...[
            const SizedBox(height: 4),
            Text(
              '${Formatters.currency(waiting)} waiting for confirmation',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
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
    } else if (loan.status == Loan.accepted && !iAmLender) {
      final double left = provider.amountLeftToAdd(loan);
      if (left > 0) {
        children.add(
          FilledButton.icon(
            // Wait for the payments to load: "left" needs them.
            onPressed: busy || provider.isLoadingPayments
                ? null
                : () => _addPayment(loan, left),
            icon: const Icon(Icons.add),
            label: const Text('Add payment'),
          ),
        );
      } else {
        children.add(
          Text(
            'You have added payments for the full amount. '
            'Waiting for @$otherUsername to confirm them.',
            style: theme.textTheme.bodyMedium,
          ),
        );
      }
    } else if (loan.status == Loan.accepted && provider.canMarkAsPaid(loan)) {
      children.add(
        Text(
          'All payments are confirmed and nothing is left to pay.',
          style: theme.textTheme.bodyMedium,
        ),
      );
      children.add(const SizedBox(height: 12));
      children.add(
        FilledButton.icon(
          onPressed: busy ? null : () => _markAsPaid(loan),
          icon: const Icon(Icons.verified_outlined),
          label: const Text('Mark as Paid'),
        ),
      );
    } else if (loan.status == Loan.accepted) {
      children.add(
        Text(
          'When @$otherUsername pays you, confirm the payment below.',
          style: theme.textTheme.bodyMedium,
        ),
      );
    } else if (loan.status == Loan.paid) {
      // Same message for both users; no buttons, the loan is closed.
      children.add(
        Text(
          'This loan is fully paid and closed.',
          style: theme.textTheme.bodyMedium,
        ),
      );
    }

    // Lender + accepted + something still owed: Send reminder (section 6).
    if (loan.status == Loan.accepted && iAmLender && loan.remainingAmount > 0) {
      children.add(const SizedBox(height: 12));
      children.add(
        OutlinedButton.icon(
          onPressed: busy ? null : () => _sendReminder(loan, otherUsername),
          icon: const Icon(Icons.notifications_active_outlined),
          label: const Text('Send reminder'),
        ),
      );
    }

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

  /// The payment history card: a spinner, an error, an empty message, or
  /// one PaymentTile per payment.
  Widget _buildPayments(LoanProvider provider, Loan loan, bool iAmLender) {
    final ThemeData theme = Theme.of(context);
    final List<Payment> payments = provider.paymentsFor(loan.id);
    final bool busy = provider.isBusy;

    final Widget content;
    if (provider.isLoadingPayments && payments.isEmpty) {
      content = const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    } else if (provider.paymentsErrorMessage != null && payments.isEmpty) {
      content = Text(
        '${provider.paymentsErrorMessage}\nPull down to try again.',
        style: theme.textTheme.bodyMedium,
      );
    } else if (payments.isEmpty) {
      content = Row(
        children: [
          Icon(
            Icons.receipt_long_outlined,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'No payments yet.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      );
    } else {
      content = Column(
        children: [
          for (final Payment payment in payments)
            PaymentTile(
              payment: payment,
              // Only unconfirmed payments on an accepted loan get a button:
              // Confirm for the lender, delete for the borrower.
              onConfirm:
                  iAmLender &&
                      !payment.confirmed &&
                      loan.status == Loan.accepted &&
                      !busy
                  ? () => _confirmPayment(loan, payment)
                  : null,
              onDelete:
                  !iAmLender &&
                      !payment.confirmed &&
                      loan.status == Loan.accepted &&
                      !busy
                  ? () => _deletePayment(loan, payment)
                  : null,
            ),
        ],
      );
    }

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Payment history', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            content,
          ],
        ),
      ),
    );
  }
}
