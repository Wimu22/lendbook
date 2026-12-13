import 'package:material_ui/material_ui.dart';

import '../utils/app_theme.dart';
import '../utils/formatters.dart';

/// Red card at the top of the Cash Book (and later the Dashboard) showing
/// the balance in large text, with total income and total expense below.
/// It only displays the numbers it is given, so it can be reused anywhere.
class BalanceHeader extends StatelessWidget {
  final double balance;
  final double totalIncome;
  final double totalExpense;

  const BalanceHeader({
    super.key,
    required this.balance,
    required this.totalIncome,
    required this.totalExpense,
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    // White text on the red background (section 7).
    final Color textColor = theme.colorScheme.onPrimary;

    // Formatters.currency(-500) would give "Rs. -500.00", so show the
    // minus sign in front instead: "− Rs. 500.00".
    final String balanceText = balance < 0
        ? '− ${Formatters.currency(-balance)}'
        : Formatters.currency(balance);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        // Brand red fading to the darker red (section 7: gradient end).
        gradient: const LinearGradient(
          colors: [AppTheme.primary, AppTheme.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Balance',
            style: theme.textTheme.titleMedium?.copyWith(color: textColor),
          ),
          const SizedBox(height: 4),
          Text(
            balanceText,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: textColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildTotal(
                  theme: theme,
                  icon: Icons.arrow_upward,
                  label: 'Income',
                  amountText: '+ ${Formatters.currency(totalIncome)}',
                ),
              ),
              Expanded(
                child: _buildTotal(
                  theme: theme,
                  icon: Icons.arrow_downward,
                  label: 'Expense',
                  amountText: '− ${Formatters.currency(totalExpense)}',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// One small "icon + label + amount" block. Green/red text would be hard
  /// to read on red, so the icon and the +/− sign show the meaning instead.
  Widget _buildTotal({
    required ThemeData theme,
    required IconData icon,
    required String label,
    required String amountText,
  }) {
    final Color textColor = theme.colorScheme.onPrimary;

    return Row(
      children: [
        Icon(icon, color: textColor, size: 20),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(color: textColor),
              ),
              Text(
                amountText,
                // Long amounts shrink with "..." instead of overflowing.
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: textColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
