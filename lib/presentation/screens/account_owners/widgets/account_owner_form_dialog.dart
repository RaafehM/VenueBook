import 'package:flutter/material.dart';
import 'package:venuebook/domain/entities/account_owner.dart';
import 'package:venuebook/presentation/shared/platform_utils.dart';

class AccountOwnerFormResult {
  AccountOwnerFormResult({required this.name, required this.isActive});

  final String name;
  final bool isActive;
}

Future<AccountOwnerFormResult?> showAccountOwnerFormDialog({
  required BuildContext context,
  AccountOwner? initialOwner,
}) {
  final isMobile = PlatformUtils.isMobilePlatform();
  
  if (isMobile) {
    // Mobile: Full-screen dialog
    return showDialog<AccountOwnerFormResult>(
      context: context,
      barrierColor: Colors.black54,
      builder: (context) => Dialog(
        insetPadding: EdgeInsets.zero,
        child: _AccountOwnerFormDialog(initialOwner: initialOwner),
      ),
    );
  }
  
  // Desktop: Centered dialog
  return showDialog<AccountOwnerFormResult>(
    context: context,
    builder: (context) => _AccountOwnerFormDialog(initialOwner: initialOwner),
  );
}

class _AccountOwnerFormDialog extends StatefulWidget {
  const _AccountOwnerFormDialog({this.initialOwner});

  final AccountOwner? initialOwner;

  bool get isEditing => initialOwner != null;

  @override
  State<_AccountOwnerFormDialog> createState() =>
      _AccountOwnerFormDialogState();
}

class _AccountOwnerFormDialogState extends State<_AccountOwnerFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialOwner?.name);
    _isActive = widget.initialOwner?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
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
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Owner name'),
                maxLength: AccountOwner.maxNameLength,
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.isEmpty) {
                    return 'Name is required';
                  }
                  if (trimmed.length > AccountOwner.maxNameLength) {
                    return 'Name cannot exceed ${AccountOwner.maxNameLength} characters';
                  }
                  return null;
                },
              ),
              if (widget.isEditing) ...[
                const SizedBox(height: 12),
                SwitchListTile(
                  value: _isActive,
                  onChanged: (value) => setState(() => _isActive = value),
                  title: const Text('Active'),
                  subtitle: const Text(
                    'Inactive owners cannot record withdrawals.',
                  ),
                ),
              ],
            ],
          ),
        ),
    );

    if (isMobile) {
      // Mobile: Full-screen with app bar
      return Scaffold(
        appBar: AppBar(
          title: Text(
            widget.isEditing ? 'Edit Account Owner' : 'Add Account Owner',
          ),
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
      title: Text(
        widget.isEditing ? 'Edit Account Owner' : 'Add Account Owner',
      ),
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
    Navigator.of(context).pop(
      AccountOwnerFormResult(
        name: _nameController.text.trim(),
        isActive: _isActive,
      ),
    );
  }
}
