import 'package:material_ui/material_ui.dart';

import '../models/cash_entry.dart';
import '../utils/app_theme.dart';
import '../utils/formatters.dart';

/// One row in the Cash Book list: arrow icon, title, date and amount.
/// Income is green with "+" and an up arrow; expense is red with "−" and a
/// down arrow, so the meaning never depends on colour alone (section 7).
class CashEntryTile extends StatelessWidget {
  final CashEntry entry;
  // What happens when the row is tapped (the Cash Book opens the edit form).
  final VoidCallback? onTap;

  const CashEntryTile({super.key, required this.entry, this.onTap});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    final bool isIncome = entry.isIncome;
    final Color color = isIncome ? AppTheme.income : AppTheme.expense;
    final IconData icon = isIncome ? Icons.arrow_upward : Icons.arrow_downward;
    final String sign = isIncome ? '+' : '−';

    return Card(
      margin: AppTheme.cardMargin,
      child: ListTile(
        onTap: onTap,
        // Rounded like the card, so the tap ripple stays inside the corners.
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: CircleAvatar(
          // A light tint of the same colour behind the arrow.
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(icon, color: color),
        ),
        // Title and amount share the first line, so the date below always
        // has the full width.
        title: Row(
          children: [
            Expanded(
              child: Text(
                entry.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium,
              ),
            ),
            const SizedBox(width: 12),
            // A long amount gets smaller instead of pushing the title away.
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 130),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$sign ${Formatters.currency(entry.amount)}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
        subtitle: Text(Formatters.date(entry.date)),
      ),
    );
  }
}
