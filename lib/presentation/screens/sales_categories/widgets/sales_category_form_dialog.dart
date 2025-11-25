import 'package:flutter/material.dart';
import 'package:venuebook/domain/entities/sales_category.dart';

class SalesCategoryFormResult {
  SalesCategoryFormResult({
    required this.name,
    this.description,
    required this.isActive,
  });

  final String name;
  final String? description;
  final bool isActive;
}

Future<SalesCategoryFormResult?> showSalesCategoryFormDialog({
  required BuildContext context,
  SalesCategory? initialCategory,
}) {
  return showDialog<SalesCategoryFormResult>(
    context: context,
    builder: (context) =>
        _SalesCategoryFormDialog(initialCategory: initialCategory),
  );
}

class _SalesCategoryFormDialog extends StatefulWidget {
  const _SalesCategoryFormDialog({this.initialCategory});

  final SalesCategory? initialCategory;

  bool get isEditing => initialCategory != null;

  @override
  State<_SalesCategoryFormDialog> createState() =>
      _SalesCategoryFormDialogState();
}

class _SalesCategoryFormDialogState extends State<_SalesCategoryFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.initialCategory?.name);
    _descriptionController =
        TextEditingController(text: widget.initialCategory?.description);
    _isActive = widget.initialCategory?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.isEditing ? 'Edit Sales Category' : 'Add Sales Category',
      ),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Category name'),
                maxLength: SalesCategory.maxNameLength,
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.isEmpty) {
                    return 'Name is required';
                  }
                  if (trimmed.length > SalesCategory.maxNameLength) {
                    return 'Name cannot exceed ${SalesCategory.maxNameLength} characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                decoration:
                    const InputDecoration(labelText: 'Description (optional)'),
                maxLength: SalesCategory.maxDescriptionLength,
                maxLines: 3,
                validator: (value) {
                  if (value != null && value.trim().isNotEmpty) {
                    final trimmed = value.trim();
                    if (trimmed.length > SalesCategory.maxDescriptionLength) {
                      return 'Description cannot exceed ${SalesCategory.maxDescriptionLength} characters';
                    }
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
    final result = SalesCategoryFormResult(
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      isActive: _isActive,
    );
    Navigator.of(context).pop(result);
  }
}

