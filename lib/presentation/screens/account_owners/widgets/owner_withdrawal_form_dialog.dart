import 'package:flutter/material.dart';
import 'package:venuebook/application/use_cases/owner_withdrawal/owner_withdrawal_use_cases.dart';
import 'package:venuebook/domain/entities/owner_withdrawal.dart';

Future<OwnerWithdrawalInput?> showOwnerWithdrawalFormDialog({
  required BuildContext context,
  required Map<String, String> ownerNames,
  OwnerWithdrawal? initialWithdrawal,
}) {
  return showDialog<OwnerWithdrawalInput>(
    context: context,
    builder: (context) => _OwnerWithdrawalFormDialog(
      ownerNames: ownerNames,
      initialWithdrawal: initialWithdrawal,
    ),
  );
}

class _OwnerWithdrawalFormDialog extends StatefulWidget {
  const _OwnerWithdrawalFormDialog({
    required this.ownerNames,
    this.initialWithdrawal,
  });

  final Map<String, String> ownerNames;
  final OwnerWithdrawal? initialWithdrawal;

  bool get isEditing => initialWithdrawal != null;

  @override
  State<_OwnerWithdrawalFormDialog> createState() =>
      _OwnerWithdrawalFormDialogState();
}

class _OwnerWithdrawalFormDialogState
    extends State<_OwnerWithdrawalFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _purposeController;
  late DateTime _withdrawalDate;
  late String _selectedOwnerId;

  @override
  void initState() {
    super.initState();
    final withdrawal = widget.initialWithdrawal;
    _amountController = TextEditingController(
      text: withdrawal?.amount.toStringAsFixed(2) ?? '',
    );
    _purposeController = TextEditingController(text: withdrawal?.purpose ?? '');
    _withdrawalDate = withdrawal?.withdrawalDate ?? DateTime.now();
    _selectedOwnerId =
        withdrawal?.accountOwnerId ?? widget.ownerNames.keys.firstOrNull ?? '';
  }

  @override
  void dispose() {
    _amountController.dispose();
    _purposeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.isEditing ? 'Edit Withdrawal' : 'Record Withdrawal'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _selectedOwnerId.isEmpty ? null : _selectedOwnerId,
                  decoration: const InputDecoration(labelText: 'Account owner'),
                  items: widget.ownerNames.entries
                      .map(
                        (entry) => DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                      )
                      .toList(),
                  validator: (value) => (value == null || value.isEmpty)
                      ? 'Select an owner'
                      : null,
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedOwnerId = value);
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
                  label: 'Withdrawal date',
                  date: _withdrawalDate,
                  onChanged: (value) => setState(() => _withdrawalDate = value),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _purposeController,
                  decoration: const InputDecoration(labelText: 'Purpose'),
                  maxLines: 3,
                  maxLength: OwnerWithdrawal.maxPurposeLength,
                  validator: (value) {
                    final trimmed = value?.trim() ?? '';
                    if (trimmed.isEmpty) {
                      return 'Purpose is required';
                    }
                    if (trimmed.length > OwnerWithdrawal.maxPurposeLength) {
                      return 'Purpose cannot exceed '
                          '${OwnerWithdrawal.maxPurposeLength} characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 4),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Withdrawals currently deduct from overall profit. '
                    'Share-based deductions will arrive in a future update.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: Text(widget.isEditing ? 'Save' : 'Record'),
        ),
      ],
    );
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    Navigator.of(context).pop(
      OwnerWithdrawalInput(
        accountOwnerId: _selectedOwnerId,
        amount: double.parse(_amountController.text),
        purpose: _purposeController.text.trim(),
        withdrawalDate: _withdrawalDate,
      ),
    );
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

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
