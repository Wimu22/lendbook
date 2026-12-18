import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/cash_entry.dart';
import '../providers/cash_provider.dart';
import '../utils/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/validators.dart';

/// Form to add a new cash entry, or edit an existing one.
/// Opened with no [entry] from the + button (add mode), or with the tapped
/// [entry] from the list (edit mode, fields filled in).
class CashEntryFormScreen extends StatefulWidget {
  final CashEntry? entry;

  const CashEntryFormScreen({super.key, this.entry});

  @override
  State<CashEntryFormScreen> createState() => _CashEntryFormScreenState();
}

class _CashEntryFormScreenState extends State<CashEntryFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  String _type = CashEntry.expense; // most entries are spending
  DateTime _date = DateTime.now();
  bool _isSaving = false;

  bool get _isEditing => widget.entry != null;

  @override
  void initState() {
    super.initState();
    // In edit mode, start with the entry's current values.
    final CashEntry? entry = widget.entry;
    if (entry != null) {
      _titleController.text = entry.title;
      // Show "2500" rather than "2500.0", but keep real decimals like "99.5".
      _amountController.text = entry.amount == entry.amount.roundToDouble()
          ? entry.amount.toInt().toString()
          : entry.amount.toString();
      _noteController.text = entry.note;
      _type = entry.type;
      _date = entry.date;
    }
  }

  @override
  void dispose() {
    // Controllers hold resources, so free them when the screen closes.
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) return; // user pressed Cancel

    setState(() {
      // The picker gives midnight; keep the old time of day so entries on
      // the same day still sort in the order they were added.
      _date = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _date.hour,
        _date.minute,
        _date.second,
      );
    });
  }

  Future<void> _save() async {
    // Shows the red messages under invalid fields and stops here.
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final CashProvider cash = context.read<CashProvider>();
    // The validator already checked this is a number, so parse is safe.
    final double amount = double.parse(
      _amountController.text.trim().replaceAll(',', ''),
    );

    final bool success;
    final CashEntry? oldEntry = widget.entry;
    if (oldEntry == null) {
      success = await cash.addEntry(
        title: _titleController.text,
        amount: amount,
        type: _type,
        date: _date,
        note: _noteController.text,
      );
    } else {
      // Same id and owner, new values: replaces the old entry.
      success = await cash.updateEntry(
        CashEntry(
          id: oldEntry.id,
          userId: oldEntry.userId,
          title: _titleController.text.trim(),
          amount: amount,
          type: _type,
          date: _date,
          note: _noteController.text.trim(),
        ),
      );
    }

    // The screen may have been closed while saving.
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(cash.errorMessage ?? 'Could not save the entry.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Entry' : 'Add Entry')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          // Not a ListView: that removes fields that are scrolled away, and
          // then validate() would skip them.
          child: SingleChildScrollView(
            padding: AppTheme.pagePadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Income or expense. Each option has an icon and a label,
                // not only a colour (section 7).
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: CashEntry.income,
                      icon: Icon(Icons.arrow_upward),
                      label: Text('Income'),
                    ),
                    ButtonSegment(
                      value: CashEntry.expense,
                      icon: Icon(Icons.arrow_downward),
                      label: Text('Expense'),
                    ),
                  ],
                  selected: {_type},
                  onSelectionChanged: (Set<String> selection) {
                    setState(() => _type = selection.first);
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Title',
                    hintText: 'e.g. Salary, Groceries',
                    prefixIcon: Icon(Icons.title),
                  ),
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  validator: Validators.title,
                ),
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
                  onTap: _pickDate,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Date',
                      prefixIcon: Icon(Icons.event_outlined),
                    ),
                    child: Text(Formatters.date(_date)),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _noteController,
                  decoration: const InputDecoration(
                    labelText: 'Note (optional)',
                    prefixIcon: Icon(Icons.notes),
                  ),
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 3,
                  minLines: 1,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  // Disabled while saving so the entry is not saved twice.
                  onPressed: _isSaving ? null : _save,
                  child: _isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_isEditing ? 'Save Changes' : 'Add Entry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
