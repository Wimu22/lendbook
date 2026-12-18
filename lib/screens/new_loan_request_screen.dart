import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/user_model.dart';
import '../providers/loan_provider.dart';
import '../utils/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/validators.dart';
import '../widgets/offline_banner.dart';

/// Form where the borrower asks a lender for a loan.
/// Steps: find the lender by username, then enter amount, due date and an
/// optional note, then send. Closes with `true` when the request was sent,
/// so the Loans screen knows to refresh its list.
class NewLoanRequestScreen extends StatefulWidget {
  const NewLoanRequestScreen({super.key});

  @override
  State<NewLoanRequestScreen> createState() => _NewLoanRequestScreenState();
}

class _NewLoanRequestScreenState extends State<NewLoanRequestScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  // The lender found by the Find button. null = nobody found yet, and then
  // "Send Request" stays disabled.
  UserModel? _lender;
  // Shown under the username field when Find fails, e.g. "User not found".
  String? _searchError;

  // null until the user picks a date.
  DateTime? _dueDate;
  // Only shown after the user presses Send, not as soon as the screen opens.
  String? _dueDateError;

  @override
  void dispose() {
    // Controllers hold resources, so free them when the screen closes.
    _usernameController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  /// Looks up the username typed in the field.
  Future<void> _findLender() async {
    // Hide the keyboard so the result under the field can be seen.
    FocusScope.of(context).unfocus();

    // Forget any earlier result while the new search runs. This also means
    // "searching" always has _lender == null, and "sending" never does,
    // so the build method knows which button should show the spinner.
    setState(() {
      _lender = null;
      _searchError = null;
    });

    final LoanProvider loans = context.read<LoanProvider>();
    // The provider checks for an empty username and for your own username.
    final UserModel? found = await loans.searchUser(_usernameController.text);

    // The screen may have been closed while searching.
    if (!mounted) return;
    setState(() {
      _lender = found;
      _searchError = found == null ? loans.errorMessage : null;
    });
  }

  /// Called whenever the username text changes. The found lender belongs
  /// to the OLD text, so forget them; the user must press Find again.
  /// Otherwise you could find "kamal", then type "nimal" and send to kamal.
  void _onUsernameChanged(String _) {
    if (_lender != null || _searchError != null) {
      setState(() {
        _lender = null;
        _searchError = null;
      });
    }
  }

  Future<void> _pickDueDate() async {
    final DateTime now = DateTime.now();
    final DateTime tomorrow = DateTime(now.year, now.month, now.day + 1);

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? tomorrow,
      // Starts from tomorrow, so past dates and today cannot be chosen.
      firstDate: tomorrow,
      lastDate: DateTime(now.year + 5),
    );
    if (picked == null) return; // user pressed Cancel

    setState(() {
      _dueDate = picked;
      _dueDateError = null;
    });
  }

  Future<void> _sendRequest() async {
    final UserModel? lender = _lender;
    if (lender == null) return; // button is disabled, but be safe

    // Check every field, and show the red messages under the invalid ones.
    // The due date is not a TextFormField, so it is checked separately.
    final bool fieldsValid = _formKey.currentState!.validate();
    final String? dateError = Validators.dueDate(_dueDate);
    setState(() => _dueDateError = dateError);
    if (!fieldsValid || dateError != null) return;

    final LoanProvider loans = context.read<LoanProvider>();
    // The validator already checked this is a number, so parse is safe.
    final double amount = double.parse(
      _amountController.text.trim().replaceAll(',', ''),
    );

    final bool success = await loans.createLoanRequest(
      lender: lender,
      amount: amount,
      dueDate: _dueDate!,
      note: _noteController.text,
    );

    if (!mounted) return;
    if (success) {
      // true tells the Loans screen that a request was sent.
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(loans.errorMessage ?? 'Could not send the request.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // watch: rebuild when isBusy changes, to show the spinners.
    final bool isBusy = context.watch<LoanProvider>().isBusy;

    return Scaffold(
      appBar: AppBar(title: const Text('New Loan Request')),
      body: SafeArea(
        child: Column(
          children: [
            const OfflineBanner(),
            Expanded(
              child: Form(
                key: _formKey,
                // Not a ListView: that removes fields that are scrolled away, and
                // then validate() would skip them.
                child: SingleChildScrollView(
                  padding: AppTheme.pagePadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildUsernameRow(isBusy),
                      const SizedBox(height: 8),
                      _buildSearchResult(),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _amountController,
                        decoration: const InputDecoration(
                          labelText: 'Amount',
                          prefixText: 'Rs. ',
                          prefixIcon: Icon(Icons.payments_outlined),
                        ),
                        // Number keyboard with a decimal point.
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textInputAction: TextInputAction.next,
                        validator: Validators.amount,
                      ),
                      const SizedBox(height: 16),
                      // Looks like the other fields, but opens a date picker on tap.
                      InkWell(
                        onTap: _pickDueDate,
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: 'Due date',
                            prefixIcon: const Icon(Icons.event_outlined),
                            errorText: _dueDateError,
                          ),
                          child: Text(
                            _dueDate == null
                                ? 'Choose a date'
                                : Formatters.date(_dueDate!),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _noteController,
                        decoration: const InputDecoration(
                          labelText: 'Note (optional)',
                          hintText: 'e.g. For the bike repair',
                          prefixIcon: Icon(Icons.notes),
                        ),
                        textCapitalization: TextCapitalization.sentences,
                        maxLines: 3,
                        minLines: 1,
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        // Enabled only when a lender was found and nothing is
                        // running, so the request cannot be sent twice.
                        onPressed: (_lender == null || isBusy) ? null : _sendRequest,
                        child: (isBusy && _lender != null)
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Send Request'),
                      ),
                      if (_lender == null) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Find the lender first to send the request.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppTheme.textSecondary,
                              ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Username field with the Find button next to it.
  Widget _buildUsernameRow(bool isBusy) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TextFormField(
            controller: _usernameController,
            decoration: const InputDecoration(
              labelText: "Lender's username",
              prefixIcon: Icon(Icons.person_search_outlined),
            ),
            // Usernames are lowercase; don't let the keyboard add capitals.
            autocorrect: false,
            textCapitalization: TextCapitalization.none,
            textInputAction: TextInputAction.search,
            onChanged: _onUsernameChanged,
            // The keyboard's search key must also wait for a running search.
            onFieldSubmitted: (_) => isBusy ? null : _findLender(),
            // Only check that it is filled in; whether the user exists is
            // checked by the Find button.
            validator: (String? value) {
              if ((value ?? '').trim().isEmpty) {
                return "Please enter the lender's username";
              }
              return null;
            },
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          // Same height as the text field, so they line up.
          height: 56,
          child: OutlinedButton(
            onPressed: isBusy ? null : _findLender,
            // Narrower than normal, to leave more room for the username.
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            child: (isBusy && _lender == null)
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Find'),
          ),
        ),
      ],
    );
  }

  /// The line under the username field: the found user's name, or why the
  /// search failed. Uses an icon as well as colour (section 7).
  Widget _buildSearchResult() {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final UserModel? lender = _lender;

    if (lender != null) {
      return Row(
        children: [
          const Icon(Icons.check_circle, color: AppTheme.income, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Lender: ${lender.displayName} (@${lender.username})',
              style: textTheme.bodyMedium?.copyWith(color: AppTheme.income),
            ),
          ),
        ],
      );
    }

    final String? error = _searchError;
    if (error != null) {
      final Color errorColor = Theme.of(context).colorScheme.error;
      return Row(
        children: [
          Icon(Icons.error_outline, color: errorColor, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              error,
              style: textTheme.bodyMedium?.copyWith(color: errorColor),
            ),
          ),
        ],
      );
    }

    return const SizedBox.shrink(); // nothing searched yet
  }
}
