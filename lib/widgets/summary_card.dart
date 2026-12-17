import 'package:material_ui/material_ui.dart';

import '../utils/formatters.dart';

/// A small white card with an icon, a label and an amount.
/// Used on the Dashboard for "I owe" and "Owed to me".
class SummaryCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final double amount;
  // Colour of the icon. The label and icon always explain the meaning too,
  // so the colour is never the only hint (PROJECT_PLAN.md section 7).
  final Color color;

  const SummaryCard({
    super.key,
    required this.icon,
    required this.label,
    required this.amount,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Card(
      // No margin: the Dashboard puts the space between the two cards.
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 8),
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            // FittedBox shrinks a long amount (e.g. Rs. 1,250,000.00) so it
            // still fits on one line in the half-width card.
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                Formatters.currency(amount),
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
