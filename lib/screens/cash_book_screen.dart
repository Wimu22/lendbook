import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/cash_entry.dart';
import '../providers/cash_provider.dart';
import '../utils/app_theme.dart';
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
          Expanded(child: _buildList(context, cash)),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add entry',
        // No entry given: the form opens in add mode.
        onPressed: () => _openForm(context, null),
        child: const Icon(Icons.add),
      ),
    );
  }

  /// The list of entries, or a message when there is nothing to show.
  /// No loading spinner: Hive reads from the phone instantly, so the list
  /// is already loaded when the user logs in (CashProvider.setUser).
  Widget _buildList(BuildContext context, CashProvider cash) {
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
        final CashEntry entry = entries[index];
        return Dismissible(
          // The id tells Flutter exactly which row was swiped away.
          key: ValueKey(entry.id),
          direction: DismissDirection.endToStart, // swipe right-to-left
          background: _buildDeleteBackground(context),
          // Runs when the swipe finishes. The row is only removed if the
          // delete really worked; if it failed, the row slides back.
          confirmDismiss: (_) => _deleteEntry(context, cash, entry),
          child: CashEntryTile(
            entry: entry,
            onTap: () => _openForm(context, entry),
          ),
        );
      },
    );
  }

  /// Opens the add/edit form. [entry] is null for add, or the entry to edit.
  /// No need to refresh afterwards: CashProvider notifies this screen.
  void _openForm(BuildContext context, CashEntry? entry) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CashEntryFormScreen(entry: entry)),
    );
  }

  /// Deletes [entry] and shows a SnackBar with an Undo button.
  /// Returns true if it was deleted, which tells Dismissible to remove the row.
  Future<bool> _deleteEntry(
    BuildContext context,
    CashProvider cash,
    CashEntry entry,
  ) async {
    // Saved before the await: after it, this row may no longer exist.
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    final bool success = await cash.deleteEntry(entry.id);

    // Hide an older "deleted" message so they don't queue up.
    messenger.hideCurrentSnackBar();
    if (!success) {
      messenger.showSnackBar(
        SnackBar(content: Text(cash.errorMessage ?? 'Could not delete.')),
      );
      return false;
    }

    messenger.showSnackBar(
      SnackBar(
        content: Text('"${entry.title}" deleted'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            // We still have the whole entry, so save it back with the same id.
            final bool restored = await cash.restoreEntry(entry);
            if (!restored) {
              messenger.showSnackBar(
                SnackBar(content: Text(cash.errorMessage ?? 'Could not undo.')),
              );
            }
          },
        ),
      ),
    );
    return true;
  }

  /// The red area with a bin icon shown behind a row while it is swiped.
  Widget _buildDeleteBackground(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Container(
      // Same margin and corners as the card, so it lines up behind it.
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      alignment: Alignment.centerRight,
      decoration: BoxDecoration(
        color: colors.error,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Delete', style: TextStyle(color: colors.onError)),
          const SizedBox(width: 8),
          Icon(Icons.delete_outline, color: colors.onError),
        ],
      ),
    );
  }
}
