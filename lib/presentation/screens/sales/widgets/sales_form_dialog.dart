import 'package:flutter/material.dart';
import 'package:venuebook/application/use_cases/sale/sale_use_cases.dart';
import 'package:venuebook/domain/entities/sale.dart';
import 'package:venuebook/presentation/shared/platform_utils.dart';
import 'package:venuebook/presentation/widgets/attachments/attachment_draft.dart';
import 'package:venuebook/presentation/widgets/attachments/attachment_picker_field.dart';

class SaleFormResult {
  SaleFormResult({
    required this.input,
    required this.attachments,
  });

  final SaleInput input;
  final List<AttachmentDraft> attachments;
}

Future<SaleFormResult?> showSaleFormDialog({
  required BuildContext context,
  Sale? initialSale,
  Map<String, String> locationNames = const {},
  Map<String, String> categoryNames = const {},
}) {
  final isMobile = PlatformUtils.isMobilePlatform();
  
  if (isMobile) {
    // Mobile: Full-screen dialog
    return showDialog<SaleFormResult>(
      context: context,
      barrierColor: Colors.black54,
      builder: (context) => Dialog(
        insetPadding: EdgeInsets.zero,
        child: _SaleFormDialog(
          initialSale: initialSale,
          locationNames: locationNames,
          categoryNames: categoryNames,
        ),
      ),
    );
  }
  
  // Desktop: Centered dialog
  return showDialog<SaleFormResult>(
    context: context,
    builder: (context) => _SaleFormDialog(
      initialSale: initialSale,
      locationNames: locationNames,
      categoryNames: categoryNames,
    ),
  );
}

class _SaleFormDialog extends StatefulWidget {
  const _SaleFormDialog({
    this.initialSale,
    required this.locationNames,
    required this.categoryNames,
  });

  final Sale? initialSale;
  final Map<String, String> locationNames;
  final Map<String, String> categoryNames;

  bool get isEditing => initialSale != null;

  @override
  State<_SaleFormDialog> createState() => _SaleFormDialogState();
}

class _SaleFormDialogState extends State<_SaleFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _notesController;
  late DateTime _transactionDate;
  late String _selectedLocationId;
  String? _selectedCategoryId;
  final List<AttachmentDraft> _attachments = [];

  @override
  void initState() {
    super.initState();
    final sale = widget.initialSale;
    _amountController = TextEditingController(
      text: sale?.amount.toStringAsFixed(2) ?? '',
    );
    _notesController = TextEditingController(text: sale?.notes ?? '');
    _transactionDate = sale?.transactionDate ?? DateTime.now();
    _selectedLocationId =
        sale?.locationId ?? widget.locationNames.keys.firstOrNull ?? '';
    _selectedCategoryId = sale?.categoryId;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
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
                if (widget.categoryNames.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedCategoryId,
                    decoration: const InputDecoration(
                      labelText: 'Category (optional)',
                    ),
                    items: [
                      const DropdownMenuItem<String>(
                        value: null,
                        child: Text('None'),
                      ),
                      ...widget.categoryNames.entries.map(
                        (entry) => DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _selectedCategoryId = value;
                      });
                    },
                  ),
                ],
                const SizedBox(height: 12),
                _DatePickerField(
                  label: 'Transaction date',
                  date: _transactionDate,
                  onChanged: (value) =>
                      setState(() => _transactionDate = value),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesController,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                  ),
                  maxLines: 3,
                  maxLength: Sale.maxNotesLength,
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
          title: Text(widget.isEditing ? 'Edit Sale' : 'Add Sale'),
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
      title: Text(widget.isEditing ? 'Edit Sale' : 'Add Sale'),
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
    final input = SaleInput(
        locationId: _selectedLocationId,
        amount: double.parse(_amountController.text),
        transactionDate: _transactionDate,
        categoryId: _selectedCategoryId,
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
    );
    Navigator.of(context).pop(
      SaleFormResult(
        input: input,
        attachments: List.unmodifiable(_attachments),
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
