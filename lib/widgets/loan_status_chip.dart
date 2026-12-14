import 'package:material_ui/material_ui.dart';

import '../models/loan.dart';
import '../utils/app_theme.dart';

/// A small chip that shows a loan's status, e.g. "Pending".
/// Every status has its own colour (section 7), but also an icon and a text
/// label, so the meaning never depends on colour alone.
class LoanStatusChip extends StatelessWidget {
  final String status; // one of Loan.pending, accepted, rejected, paid

  const LoanStatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final Color color;
    final IconData icon;
    final String label;

    switch (status) {
      case Loan.accepted:
        color = AppTheme.accepted;
        icon = Icons.check_circle_outline;
        label = 'Accepted';
      case Loan.rejected:
        color = AppTheme.rejected;
        icon = Icons.cancel_outlined;
        label = 'Rejected';
      case Loan.paid:
        color = AppTheme.income; // green: same as success
        icon = Icons.verified_outlined;
        label = 'Paid';
      default:
        color = AppTheme.pending;
        icon = Icons.hourglass_empty;
        label = 'Pending';
    }

    return Chip(
      avatar: Icon(icon, size: 16, color: color),
      label: Text(label),
      // Dark text on a light tint of the colour: easy to read even for
      // amber, which is hard to read as white-on-amber.
      labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: AppTheme.textMain,
            fontWeight: FontWeight.w600,
          ),
      backgroundColor: color.withValues(alpha: 0.15),
      side: BorderSide(color: color),
      // Compact, because it sits inside a list row.
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: const EdgeInsets.symmetric(horizontal: 4),
    );
  }
}
