import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/loan.dart';
import '../providers/loan_provider.dart';
import '../utils/formatters.dart';
import '../utils/validators.dart';

/// Dialog where the borrower enters a payment: amount and the day they
/// paid. It saves through LoanProvider and closes with `true` when the
/// payment was saved. If saving fails, the error stays inside the dialog
/// so the user does not have to type the amount again.
class AddPaymentDialog extends StatefulWidget {
  final Loan loan;
  // The most the borrower can add now (amount - paid - unconfirmed).
  final double maxAmount;

  const AddPaymentDialog({
    super.key,
    required this.loan,
    required this.maxAmount,
  });

  @override
  State<AddPaymentDialog> createState() => _AddPaymentDialogState();
}

class _AddPaymentDialogState extends State<AddPaymentDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _amountController = TextEditingController();
  // The day the money was paid. Starts as today, without the time.
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  String? _saveError;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime today = DateUtils.dateOnly(DateTime.now());
    // A payment can't be before the loan was requested or in the future.
    DateTime first = DateUtils.dateOnly(widget.loan.createdAt);
    if (first.isAfter(today)) first = today;

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: first,
      lastDate: today,
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final double amount = double.parse(
      _amountController.text.trim().replaceAll(',', ''),
    );
    final LoanProvider provider = context.read<LoanProvider>();
    setState(() => _saveError = null);

    final bool ok = await provider.addPayment(widget.loan, amount, _date);
    if (!mounted) return;

    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() => _saveError = provider.errorMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool busy = context.watch<LoanProvider>().isBusy;

    // While saving, the dialog can't be closed with the back button or by
    // tapping outside it. Otherwise the user would miss an error message.
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        title: const Text('Add payment'),
        // Lets the dialog scroll when the keyboard leaves little space.
        scrollable: true,
        content: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Left to pay: ${Formatters.currency(widget.maxAmount)}',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Amount (Rs.)',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (String? value) =>
                    Validators.paymentAmount(value, widget.maxAmount),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: busy ? null : _pickDate,
                icon: const Icon(Icons.event_outlined),
                label: Text('Paid on ${Formatters.date(_date)}'),
              ),
              if (_saveError != null) ...[
                const SizedBox(height: 12),
                Text(
                  _saveError!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: busy ? null : _save,
            child: busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save'),
          ),
        ],
      ),
    );
  }
}
