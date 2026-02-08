import 'package:flutter/material.dart';
import 'package:venuebook/domain/entities/expense_type.dart';

class ExpenseTypeFormResult {
  ExpenseTypeFormResult({
    required this.name,
    required this.isActive,
  });

  final String name;
  final bool isActive;
}

Future<ExpenseTypeFormResult?> showExpenseTypeFormDialog({
  required BuildContext context,
  ExpenseType? initialType,
}) {
  return showDialog<ExpenseTypeFormResult>(
    context: context,
    builder: (context) => _ExpenseTypeFormDialog(initialType: initialType),
  );
}

class _ExpenseTypeFormDialog extends StatefulWidget {
  const _ExpenseTypeFormDialog({this.initialType});

  final ExpenseType? initialType;

  bool get isEditing => initialType != null;

  @override
  State<_ExpenseTypeFormDialog> createState() => _ExpenseTypeFormDialogState();
}

class _ExpenseTypeFormDialogState extends State<_ExpenseTypeFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialType?.name);
    _isActive = widget.initialType?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.isEditing ? 'Edit Expense Type' : 'Add Expense Type'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Type name'),
                maxLength: ExpenseType.maxNameLength,
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.isEmpty) {
                    return 'Name is required';
                  }
                  if (trimmed.length > ExpenseType.maxNameLength) {
                    return 'Name cannot exceed ${ExpenseType.maxNameLength} characters';
                  }
                  return null;
                },
              ),
              if (widget.isEditing) ...[
                const SizedBox(height: 12),
                CheckboxListTile(
                  title: const Text('Active'),
                  value: _isActive,
                  onChanged: (value) {
                    setState(() {
                      _isActive = value ?? true;
                    });
                  },
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _handleSubmit,
          child: const Text('Save'),
        ),
      ],
    );
  }

  void _handleSubmit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final result = ExpenseTypeFormResult(
      name: _nameController.text.trim(),
      isActive: _isActive,
    );
    Navigator.of(context).pop(result);
  }
}

