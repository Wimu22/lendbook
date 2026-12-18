import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/loan.dart';
import '../providers/auth_provider.dart';
import '../providers/cash_provider.dart';
import '../providers/loan_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/reminder_provider.dart';
import '../utils/app_theme.dart';
import '../widgets/balance_header.dart';
import '../widgets/empty_state.dart';
import '../widgets/loan_card.dart';
import '../widgets/summary_card.dart';
import 'loan_detail_screen.dart';

/// Dashboard tab: cash book balance, how much I owe and am owed, and my
/// next 3 loans that are due. Pull down to refresh everything.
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

  /// Pull to refresh: reload the cash book, loans and notifications.
  Future<void> _refresh(BuildContext context) async {
    final CashProvider cash = context.read<CashProvider>();
    final LoanProvider loans = context.read<LoanProvider>();
    final NotificationProvider notifications = context
        .read<NotificationProvider>();

    cash.loadEntries(); // Hive is on the phone, so this is instant
    await loans.loadMyLoans();
    await notifications.loadMyNotifications();

    if (!context.mounted) return;
    // Show the first problem, if any. (The cash book works offline, so
    // the online loans and notifications are what can fail here.)
    final String? error =
        loans.loadErrorMessage ?? notifications.loadErrorMessage;
    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    // watch: rebuild when the cash entries or the loans change.
    final CashProvider cash = context.watch<CashProvider>();
    final LoanProvider loans = context.watch<LoanProvider>();
    final bool isLoggingOut = context.watch<AuthProvider>().isLoading;
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            // Disabled while logging out, so it can't be tapped twice.
            onPressed: isLoggingOut ? null : () => _confirmLogout(context),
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
      body: RefreshIndicator(
        onRefresh: () => _refresh(context),
        child: ListView(
          // Always scrollable, so pull to refresh works on a short page.
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            BalanceHeader(
              balance: cash.balance,
              totalIncome: cash.totalIncome,
              totalExpense: cash.totalExpense,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: SummaryCard(
                      // Same icons as the Loans tabs "I Borrowed" / "I Lent".
                      icon: Icons.call_received,
                      label: 'I owe',
                      amount: loans.totalIOwe,
                      color: AppTheme.expense,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SummaryCard(
                      icon: Icons.call_made,
                      label: 'Owed to me',
                      amount: loans.totalOwedToMe,
                      color: AppTheme.income,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
              child: Text('Upcoming due', style: theme.textTheme.titleMedium),
            ),
            ..._buildUpcoming(context, loans),
          ],
        ),
      ),
    );
  }

  /// The "Upcoming due" part: a spinner, an error, an empty message, or up
  /// to 3 LoanCards. LoanCard itself shows "Overdue" when the date passed.
  List<Widget> _buildUpcoming(BuildContext context, LoanProvider loans) {
    final List<Loan> upcoming = loans.upcomingDueLoans;

    if (loans.isLoading && upcoming.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (upcoming.isEmpty) {
      final String? error = loans.loadErrorMessage;
      return [
        error != null
            ? EmptyState(
                icon: Icons.error_outline,
                message: '$error\nPull down to try again.',
              )
            : const EmptyState(
                icon: Icons.event_available,
                message: 'No upcoming due dates.',
              ),
      ];
    }

    return [
      for (final Loan loan in upcoming)
        LoanCard(
          loan: loan,
          // Show the OTHER person: the borrower if I lent, else the lender.
          otherUsername: loans.isLender(loan)
              ? loan.borrowerUsername
              : loan.lenderUsername,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => LoanDetailScreen(loan: loan)),
          ),
        ),
    ];
  }
}
