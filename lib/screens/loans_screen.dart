import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/loan.dart';
import '../providers/loan_provider.dart';
import '../utils/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state.dart';
import '../widgets/loan_status_chip.dart';
import 'new_loan_request_screen.dart';

/// Loans tab with two inner tabs: "I Lent" (people who owe me) and
/// "I Borrowed" (people I owe). Has a search box, pull to refresh and a
/// + button that opens the New Loan Request screen.
class LoansScreen extends StatefulWidget {
  const LoansScreen({super.key});

  @override
  State<LoansScreen> createState() => _LoansScreenState();
}

class _LoansScreenState extends State<LoansScreen> {
  final TextEditingController _searchController = TextEditingController();
  // Lowercase text from the search box. Empty = show every loan.
  String _query = '';

  @override
  void initState() {
    super.initState();
    // Load the loans once the first frame is drawn. Loading straight away in
    // initState would call notifyListeners() during a build, which Flutter
    // does not allow.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<LoanProvider>().loadMyLoans();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Opens the request form. When it comes back with `true` (a request was
  /// sent), reloads the loans from Firestore and confirms with a SnackBar.
  Future<void> _openNewRequest() async {
    final bool? sent = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const NewLoanRequestScreen()),
    );

    // The tab may have been closed (e.g. logout) while the form was open.
    if (sent != true || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Loan request sent.')),
    );
    await context.read<LoanProvider>().loadMyLoans();
  }

  /// Called by pull to refresh. The spinner at the top stays until this
  /// finishes. If loading fails, tell the user with a SnackBar.
  Future<void> _refresh() async {
    final LoanProvider loans = context.read<LoanProvider>();
    await loans.loadMyLoans();

    if (!mounted) return;
    final String? error = loans.loadErrorMessage;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
  }

  /// Keeps only the loans whose other person's username contains the search
  /// text. [iLent] says which side "the other person" is on.
  List<Loan> _filter(List<Loan> loans, bool iLent) {
    if (_query.isEmpty) return loans;
    return loans.where((Loan loan) {
      final String otherUsername =
          iLent ? loan.borrowerUsername : loan.lenderUsername;
      return otherUsername.contains(_query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    // watch: rebuild whenever the loans, loading flag or error change.
    final LoanProvider loans = context.watch<LoanProvider>();

    // DefaultTabController connects the TabBar (the tab names) with the
    // TabBarView (the two lists), so swiping and tapping stay in sync.
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Loans'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.call_made), text: 'I Lent'),
              Tab(icon: Icon(Icons.call_received), text: 'I Borrowed'),
            ],
          ),
        ),
        body: Column(
          children: [
            _buildSearchBox(),
            Expanded(
              child: TabBarView(
                children: [
                  _buildTab(loans, _filter(loans.loansILent, true), true),
                  _buildTab(loans, _filter(loans.loansIBorrowed, false), false),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          tooltip: 'New loan request',
          onPressed: _openNewRequest,
          child: const Icon(Icons.add),
        ),
      ),
    );
  }

  Widget _buildSearchBox() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search by username',
          prefixIcon: const Icon(Icons.search),
          // The X button only appears when there is something to clear.
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _query = '');
                  },
                ),
        ),
        autocorrect: false,
        textInputAction: TextInputAction.search,
        // Usernames are saved in lowercase, so search in lowercase too.
        onChanged: (String value) {
          setState(() => _query = value.trim().toLowerCase());
        },
      ),
    );
  }

  /// One tab's content: a spinner, a message, or the list of loans.
  Widget _buildTab(LoanProvider provider, List<Loan> loans, bool iLent) {
    // First load: nothing to show yet, so show a spinner in the middle.
    // (When refreshing a list that is already shown, the pull-to-refresh
    // spinner is enough, so the list stays visible.)
    if (provider.isLoading && loans.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: loans.isEmpty
          ? _buildEmptyState(provider, iLent)
          : ListView.builder(
              // Always scrollable, so pull to refresh works on a short list.
              physics: const AlwaysScrollableScrollPhysics(),
              // Extra space at the bottom so the + button does not cover
              // the last row.
              padding: const EdgeInsets.only(bottom: 88),
              itemCount: loans.length,
              itemBuilder: (context, index) =>
                  _buildLoanTile(loans[index], iLent),
            ),
    );
  }

  /// Message for an empty tab. It is inside a scrollable ListView so the
  /// user can still pull down to refresh.
  Widget _buildEmptyState(LoanProvider provider, bool iLent) {
    final IconData icon;
    final String message;

    final String? error = provider.loadErrorMessage;
    if (error != null) {
      // Loading failed: say so instead of pretending there are no loans.
      icon = Icons.error_outline;
      message = '$error\nPull down to try again.';
    } else if (_query.isNotEmpty) {
      icon = Icons.search_off;
      message = 'No loans match "$_query".';
    } else if (iLent) {
      icon = Icons.call_made;
      message = 'You have not lent money to anyone yet.';
    } else {
      icon = Icons.call_received;
      message = 'You have not borrowed money yet.\nTap + to request a loan.';
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        // Gives the message some height so it sits near the middle.
        SizedBox(height: 320, child: EmptyState(icon: icon, message: message)),
      ],
    );
  }

  /// One loan row: the other person, due date, status chip and amount.
  /// Kept simple on purpose; task 4.1 replaces it with the LoanCard widget.
  Widget _buildLoanTile(Loan loan, bool iLent) {
    final ThemeData theme = Theme.of(context);
    // In "I Lent" the other person is the borrower; in "I Borrowed" the lender.
    final String otherUsername =
        iLent ? loan.borrowerUsername : loan.lenderUsername;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        // Loan Detail comes in Day 4; tapping does nothing for now.
        onTap: () {},
        // Rounded like the card, so the tap ripple stays inside the corners.
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: const CircleAvatar(
          backgroundColor: AppTheme.primaryLight,
          child: Icon(Icons.person_outline, color: AppTheme.primary),
        ),
        title: Text(
          '@$otherUsername',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Due ${Formatters.date(loan.dueDate)}'),
            const SizedBox(height: 6),
            LoanStatusChip(status: loan.status),
          ],
        ),
        trailing: Text(
          Formatters.currency(loan.amount),
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
