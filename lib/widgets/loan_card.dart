import 'package:material_ui/material_ui.dart';

import '../models/loan.dart';
import '../utils/app_theme.dart';
import '../utils/formatters.dart';
import 'loan_status_chip.dart';

/// A card that shows one loan: the other person, amount, due date, status
/// chip and a progress bar of how much has been paid.
///
/// It is reusable because it does not decide anything about the screen it
/// sits on. The parent passes in:
/// - [loan]: the data to show,
/// - [otherUsername]: who "the other person" is (the borrower in "I Lent",
///   the lender in "I Borrowed"), so the card works for both sides,
/// - [onTap]: what to do when tapped (e.g. open Loan Detail).
/// So the same card can later be used on the Dashboard ("recent loans") too.
class LoanCard extends StatelessWidget {
  final Loan loan;
  final String otherUsername;
  final VoidCallback? onTap;

  const LoanCard({
    super.key,
    required this.loan,
    required this.otherUsername,
    this.onTap,
  });

  /// True when the whole amount has been paid back.
  /// Compared in whole cents, because adding doubles can give e.g.
  /// 9999.999999 instead of 10000.
  bool get _isFullyPaid =>
      loan.status == Loan.paid ||
      (loan.paidAmount * 100).round() >= (loan.amount * 100).round();

  /// True when the due date is before today and the loan is still open.
  /// Rejected loans are left out: nobody owes anything on them.
  bool get _isOverdue {
    if (loan.status == Loan.paid || loan.status == Loan.rejected) return false;
    if (_isFullyPaid) return false;

    // Due dates are saved as midnight of the chosen day, so compare with
    // the start of today. On the due day itself the loan is not overdue yet.
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    return loan.dueDate.isBefore(today);
  }

  /// How much of the loan is paid, from 0.0 (nothing) to 1.0 (all).
  double get _progress {
    // A paid loan always shows a full bar.
    if (loan.status == Loan.paid) return 1;
    // Avoid dividing by zero for a badly saved loan with amount 0.
    if (loan.amount <= 0) return 0;
    final double value = loan.paidAmount / loan.amount;
    // clamp keeps the bar inside 0..1 even if more than the amount was paid.
    return value.clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color progressColor = _isFullyPaid
        ? AppTheme.income
        : theme.colorScheme.primary;

    return Card(
      margin: AppTheme.cardMargin,
      // clipBehavior keeps the tap ripple inside the rounded corners.
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: AppTheme.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTopRow(theme),
              const SizedBox(height: 12),
              _buildDueRow(theme),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _progress,
                  minHeight: 8,
                  color: progressColor,
                  backgroundColor: AppTheme.primaryLight,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${Formatters.currency(loan.paidAmount)} paid of '
                '${Formatters.currency(loan.amount)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Avatar, the other person's username and the loan amount.
  Widget _buildTopRow(ThemeData theme) {
    return Row(
      children: [
        CircleAvatar(
          backgroundColor: theme.colorScheme.primaryContainer,
          child: Icon(Icons.person_outline, color: theme.colorScheme.primary),
        ),
        const SizedBox(width: 12),
        // Username and amount each get half of the space. A long username
        // ends with "...", and a long amount gets smaller.
        Expanded(
          child: Text(
            '@$otherUsername',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              Formatters.currency(loan.amount),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Due date (or "Overdue" warning) on the left, status chip on the right.
  Widget _buildDueRow(ThemeData theme) {
    final bool overdue = _isOverdue;
    // Overdue: amber icon and the word "Overdue", so the meaning does not
    // depend on colour alone (section 7). The text itself stays dark,
    // because amber text on white is hard to read.
    final Color iconColor = overdue
        ? AppTheme.pending
        : theme.colorScheme.onSurfaceVariant;
    final Color textColor = overdue
        ? theme.colorScheme.onSurface
        : theme.colorScheme.onSurfaceVariant;

    return Row(
      children: [
        Icon(
          overdue ? Icons.warning_amber_rounded : Icons.event_outlined,
          size: 18,
          color: iconColor,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            overdue
                ? 'Overdue · ${Formatters.date(loan.dueDate)}'
                : 'Due ${Formatters.date(loan.dueDate)}',
            // Two lines, so a small screen still shows the whole date.
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: textColor,
              fontWeight: overdue ? FontWeight.bold : null,
            ),
          ),
        ),
        const SizedBox(width: 8),
        LoanStatusChip(status: loan.status),
      ],
    );
  }
}
