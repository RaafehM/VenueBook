import 'package:flutter/material.dart';
import 'package:venuebook/application/use_cases/expense/expense_use_cases.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/presentation/shared/platform_utils.dart';
import 'package:venuebook/presentation/widgets/attachments/attachment_draft.dart';
import 'package:venuebook/presentation/widgets/attachments/attachment_picker_field.dart';

class ExpenseFormResult {
  ExpenseFormResult({
    required this.input,
    required this.attachments,
  });

  final ExpenseInput input;
  final List<AttachmentDraft> attachments;
}

Future<ExpenseFormResult?> showExpenseFormDialog({
  required BuildContext context,
  Expense? initialExpense,
  Map<String, String> locationNames = const {},
  Map<String, String> expenseTypeNames = const {},
}) {
  final isMobile = PlatformUtils.isMobilePlatform();
  
  if (isMobile) {
    // Mobile: Full-screen dialog
    return showDialog<ExpenseFormResult>(
      context: context,
      barrierColor: Colors.black54,
      builder: (context) => Dialog(
        insetPadding: EdgeInsets.zero,
        child: _ExpenseFormDialog(
          initialExpense: initialExpense,
          locationNames: locationNames,
          expenseTypeNames: expenseTypeNames,
        ),
      ),
    );
  }
  
  // Desktop: Centered dialog
  return showDialog<ExpenseFormResult>(
    context: context,
    builder: (context) => _ExpenseFormDialog(
      initialExpense: initialExpense,
      locationNames: locationNames,
      expenseTypeNames: expenseTypeNames,
    ),
  );
}

class _ExpenseFormDialog extends StatefulWidget {
  const _ExpenseFormDialog({
    this.initialExpense,
    required this.locationNames,
    required this.expenseTypeNames,
  });

  final Expense? initialExpense;
  final Map<String, String> locationNames;
  final Map<String, String> expenseTypeNames;

  bool get isEditing => initialExpense != null;

  @override
  State<_ExpenseFormDialog> createState() => _ExpenseFormDialogState();
}

class _ExpenseFormDialogState extends State<_ExpenseFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _descriptionController;
  late DateTime _transactionDate;
  late String _selectedLocationId;
  late String _selectedExpenseTypeId;
  final List<AttachmentDraft> _attachments = [];

  @override
  void initState() {
    super.initState();
    final expense = widget.initialExpense;
    _amountController = TextEditingController(
      text: expense?.amount.toStringAsFixed(2) ?? '',
    );
    _descriptionController = TextEditingController(
      text: expense?.description ?? '',
    );
    _transactionDate = expense?.transactionDate ?? DateTime.now();
    _selectedLocationId =
        expense?.locationId ?? _firstKey(widget.locationNames) ?? '';
    _selectedExpenseTypeId =
        expense?.expenseTypeId ?? _firstKey(widget.expenseTypeNames) ?? '';
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = PlatformUtils.isMobilePlatform();
    
    final content = Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(isMobile ? 16 : 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
                DropdownButtonFormField<String>(
                  initialValue: _selectedLocationId.isEmpty
                      ? null
                      : _selectedLocationId,
                  decoration: const InputDecoration(labelText: 'Location'),
                  items: widget.locationNames.entries
                      .map(
                        (entry) => DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                      )
                      .toList(),
                  validator: (value) => (value == null || value.isEmpty)
                      ? 'Select a location'
                      : null,
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedLocationId = value;
                      });
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _selectedExpenseTypeId.isEmpty
                      ? null
                      : _selectedExpenseTypeId,
                  decoration: const InputDecoration(labelText: 'Expense type'),
                  items: widget.expenseTypeNames.entries
                      .map(
                        (entry) => DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                      )
                      .toList(),
                  validator: (value) =>
                      (value == null || value.isEmpty) ? 'Select a type' : null,
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedExpenseTypeId = value;
                      });
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _amountController,
                  decoration: const InputDecoration(labelText: 'Amount (AED)'),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) {
                    final parsed = double.tryParse(value ?? '');
                    if (parsed == null || parsed <= 0) {
                      return 'Enter a positive amount';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                _DatePickerField(
                  label: 'Transaction date',
                  date: _transactionDate,
                  onChanged: (value) =>
                      setState(() => _transactionDate = value),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(labelText: 'Description'),
                  maxLines: 3,
                  maxLength: Expense.maxDescriptionLength,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Description is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                AttachmentPickerField(
                  attachments: _attachments,
                  onChanged: (updated) {
                    setState(() {
                      _attachments
                        ..clear()
                        ..addAll(updated);
                    });
                  },
                ),
              ],
            ),
          ),
    );

    if (isMobile) {
      // Mobile: Full-screen with app bar
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.isEditing ? 'Edit Expense' : 'Add Expense'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: _submit,
              child: Text(widget.isEditing ? 'Save' : 'Create'),
            ),
          ],
        ),
        body: SafeArea(child: content),
      );
    }

    // Desktop: Centered dialog
    return AlertDialog(
      title: Text(widget.isEditing ? 'Edit Expense' : 'Add Expense'),
      content: SizedBox(
        width: 420,
        child: content,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: Text(widget.isEditing ? 'Save' : 'Create'),
        ),
      ],
    );
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final input = ExpenseInput(
        locationId: _selectedLocationId,
        expenseTypeId: _selectedExpenseTypeId,
        amount: double.parse(_amountController.text),
        transactionDate: _transactionDate,
        description: _descriptionController.text.trim(),
    );
    Navigator.of(context).pop(
      ExpenseFormResult(
        input: input,
        attachments: List.unmodifiable(_attachments),
      ),
    );
  }

  String? _firstKey(Map<String, String> map) {
    if (map.isEmpty) {
      return null;
    }
    return map.keys.first;
  }
}

class _DatePickerField extends StatelessWidget {
  const _DatePickerField({
    required this.label,
    required this.date,
    required this.onChanged,
  });

  final String label;
  final DateTime date;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date,
          firstDate: DateTime(2015),
          lastDate: DateTime.now(),
        );
        if (picked != null) {
          onChanged(picked);
        }
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today, size: 18),
            const SizedBox(width: 8),
            Text(date.toLocal().toString().split(' ').first),
          ],
        ),
      ),
    );
  }
}
