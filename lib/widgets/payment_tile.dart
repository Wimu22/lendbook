import 'package:material_ui/material_ui.dart';

import '../models/payment.dart';
import '../utils/app_theme.dart';
import '../utils/formatters.dart';

/// One row in a loan's payment history: amount, date and a label
/// "Waiting for confirmation" (amber) or "Confirmed" (green). The label
/// has an icon and text, so the meaning never depends on colour alone.
///
/// The parent decides which button to show by passing callbacks:
/// - [onConfirm] (lender) shows a "Confirm" button,
/// - [onDelete] (borrower) shows a delete button.
/// Leave both null to show no button (e.g. confirmed payments).
class PaymentTile extends StatelessWidget {
  final Payment payment;
  final VoidCallback? onConfirm;
  final VoidCallback? onDelete;

  const PaymentTile({
    super.key,
    required this.payment,
    this.onConfirm,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool confirmed = payment.confirmed;
    final Color color = confirmed ? AppTheme.income : AppTheme.pending;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.15),
        child: Icon(
          confirmed ? Icons.check_circle_outline : Icons.hourglass_empty,
          color: color,
        ),
      ),
      title: Text(
        Formatters.currency(payment.amount),
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.bold,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(Formatters.date(payment.date)),
          const SizedBox(height: 2),
          Text(
            confirmed ? 'Confirmed' : 'Waiting for confirmation',
            style: theme.textTheme.labelMedium?.copyWith(
              // Dark text: amber text on white is hard to read, and the
              // icon on the left already carries the colour.
              color: AppTheme.textMain,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      trailing: _buildButton(),
    );
  }

  /// "Confirm" for the lender, a bin icon for the borrower, or nothing.
  Widget? _buildButton() {
    if (onConfirm != null) {
      return FilledButton(
        onPressed: onConfirm,
        // Smaller than the theme's default padding, to fit in a list row.
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        child: const Text('Confirm'),
      );
    }
    if (onDelete != null) {
      return IconButton(
        tooltip: 'Delete payment',
        onPressed: onDelete,
        icon: const Icon(Icons.delete_outline),
      );
    }
    return null;
  }
}
