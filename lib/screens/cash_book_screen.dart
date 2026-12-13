import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/cash_entry.dart';
import '../providers/cash_provider.dart';
import '../widgets/balance_header.dart';
import '../widgets/cash_entry_tile.dart';
import '../widgets/empty_state.dart';
import 'cash_entry_form_screen.dart';

/// Cash Book tab: the balance at the top and the user's income and
/// expense entries below, newest first. Works offline (data is in Hive).
class CashBookScreen extends StatelessWidget {
  const CashBookScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // watch: rebuild this screen whenever CashProvider calls notifyListeners().
    final CashProvider cash = context.watch<CashProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Cash Book')),
      body: Column(
        children: [
          BalanceHeader(
            balance: cash.balance,
            totalIncome: cash.totalIncome,
            totalExpense: cash.totalExpense,
          ),
          Expanded(child: _buildList(cash)),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add entry',
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CashEntryFormScreen()),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  /// The list of entries, or a message when there is nothing to show.
  /// No loading spinner: Hive reads from the phone instantly, so the list
  /// is already loaded when the user logs in (CashProvider.setUser).
  Widget _buildList(CashProvider cash) {
    final List<CashEntry> entries = cash.entries;

    if (entries.isEmpty) {
      // If loading failed, say so instead of pretending the book is empty.
      final String? error = cash.errorMessage;
      return EmptyState(
        icon: error != null
            ? Icons.error_outline
            : Icons.account_balance_wallet_outlined,
        message: error ?? 'No entries yet.\nTap + to add your first one.',
      );
    }

    return ListView.builder(
      // Extra space at the bottom so the + button does not cover the last row.
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        return CashEntryTile(entry: entries[index]);
      },
    );
  }
}
