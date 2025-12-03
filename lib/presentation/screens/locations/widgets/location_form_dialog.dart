import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/use_cases/location/location_use_cases.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/presentation/screens/account_owners/account_owner_controller.dart';
import 'package:venuebook/presentation/shared/platform_utils.dart';

class LocationFormData {
  LocationFormData({
    required this.name,
    this.description,
    required this.shares,
    this.isActive = true,
  });

  final String name;
  final String? description;
  final List<OwnershipShareInput> shares;
  final bool isActive;
}

Future<LocationFormData?> showLocationFormDialog({
  required BuildContext context,
  Location? initialLocation,
}) {
  final isMobile = PlatformUtils.isMobilePlatform();
  
  if (isMobile) {
    // Mobile: Full-screen dialog
    return showDialog<LocationFormData>(
      context: context,
      barrierColor: Colors.black54,
      builder: (context) => Dialog(
        insetPadding: EdgeInsets.zero,
        child: _LocationFormDialog(initialLocation: initialLocation),
      ),
    );
  }
  
  // Desktop: Centered dialog
  return showDialog<LocationFormData>(
    context: context,
    builder: (context) => _LocationFormDialog(initialLocation: initialLocation),
  );
}

class _LocationFormDialog extends ConsumerStatefulWidget {
  const _LocationFormDialog({this.initialLocation});

  final Location? initialLocation;

  bool get isEditing => initialLocation != null;

  @override
  ConsumerState<_LocationFormDialog> createState() =>
      _LocationFormDialogState();
}

class _LocationFormDialogState extends ConsumerState<_LocationFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late bool _isActive;
  final List<_ShareRow> _shareRows = [];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.initialLocation?.name ?? '',
    );
    _descriptionController = TextEditingController(
      text: widget.initialLocation?.description ?? '',
    );
    _isActive = widget.initialLocation?.isActive ?? true;

    if (widget.initialLocation != null) {
      for (final share in widget.initialLocation!.ownershipShares) {
        _shareRows.add(
          _ShareRow(
            id: share.id,
            ownerName: share.ownerName,
            accountOwnerId: share.accountOwnerId,
            sharePercentage: share.sharePercentage.toStringAsFixed(1),
          ),
        );
      }
    } else {
      _shareRows.add(
        _ShareRow(ownerName: '', sharePercentage: '100', accountOwnerId: null),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    for (final row in _shareRows) {
      row.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = PlatformUtils.isMobilePlatform();
    final ownersController = ref.read(accountOwnersControllerProvider.notifier);
    
    // Ensure owners are loaded
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ownersController.ensureLoaded();
    });
    
    final content = Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(isMobile ? 16 : 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Location name',
                    hintText: 'e.g. Downtown Café',
                  ),
                  maxLength: Location.maxNameLength,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Name is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'Optional details about this location',
                  ),
                  maxLength: Location.maxDescriptionLength,
                  minLines: 2,
                  maxLines: 4,
                ),
                if (widget.isEditing) ...[
                  const SizedBox(height: 12),
                  SwitchListTile(
                    value: _isActive,
                    title: const Text('Active location'),
                    subtitle: const Text(
                      'Inactive locations remain in reports but are hidden in lists.',
                    ),
                    onChanged: (value) => setState(() => _isActive = value),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Text(
                      'Ownership Shares',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const Spacer(),
                    Text(
                      'Total: ${_currentTotal.toStringAsFixed(1)}%',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ..._shareRows.map(_buildShareRow),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _addShareRow,
                    icon: const Icon(Icons.add),
                    label: const Text('Add Owner'),
                  ),
                ),
              ],
            ),
          ),
    );

    if (isMobile) {
      // Mobile: Full-screen with app bar
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.isEditing ? 'Edit Location' : 'Add Location'),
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
      title: Text(widget.isEditing ? 'Edit Location' : 'Add Location'),
      content: SizedBox(
        width: 520,
        child: content,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: Text(widget.isEditing ? 'Save Changes' : 'Create Location'),
        ),
      ],
    );
  }

  Widget _buildShareRow(_ShareRow row) {
    final isRemovable = _shareRows.length > 1;
    final ownersState = ref.watch(accountOwnersControllerProvider);
    final owners = ownersState.owners.where((o) => o.isActive).toList();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: DropdownButtonFormField<String?>(
              initialValue: row.accountOwnerId,
              decoration: const InputDecoration(labelText: 'Owner'),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Select owner...'),
                ),
                ...owners.map(
                  (owner) => DropdownMenuItem<String?>(
                    value: owner.id,
                    child: Text(owner.name),
                  ),
                ),
              ],
              onChanged: (value) {
                setState(() {
                  row.accountOwnerId = value;
                  if (value != null) {
                    final owner = owners.firstWhere((o) => o.id == value);
                    row.ownerName = owner.name;
                  } else {
                    row.ownerName = null;
                  }
                });
              },
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Owner selection required';
                }
                return null;
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: TextFormField(
              controller: row.shareController,
              decoration: const InputDecoration(labelText: 'Share %'),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => setState(() {}),
              validator: (value) {
                final parsed = double.tryParse(value ?? '');
                if (parsed == null) {
                  return 'Enter a number';
                }
                if (parsed < 0 || parsed > 100) {
                  return '0 - 100';
                }
                return null;
              },
            ),
          ),
          IconButton(
            onPressed: isRemovable ? () => _removeShareRow(row) : null,
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Remove owner',
          ),
        ],
      ),
    );
  }

  void _addShareRow() {
    setState(() {
      _shareRows.add(_ShareRow(ownerName: '', sharePercentage: '0'));
    });
  }

  void _removeShareRow(_ShareRow row) {
    setState(() {
      _shareRows.remove(row);
      row.dispose();
    });
  }

  double get _currentTotal {
    return _shareRows.fold<double>(
      0,
      (sum, row) => sum + (double.tryParse(row.shareController.text) ?? 0),
    );
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final shares = _shareRows
        .map(
          (row) {
            if (row.accountOwnerId == null || row.ownerName == null) {
              throw StateError('Owner must be selected for all shares');
            }
            return OwnershipShareInput(
              id: row.id,
              ownerName: row.ownerName!,
              sharePercentage: double.tryParse(row.shareController.text) ?? 0,
              accountOwnerId: row.accountOwnerId,
            );
          },
        )
        .toList();

    Navigator.of(context).pop(
      LocationFormData(
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        shares: shares,
        isActive: _isActive,
      ),
    );
  }
}

class _ShareRow {
  _ShareRow({
    this.id,
    required String ownerName,
    required String sharePercentage,
    this.accountOwnerId,
  }) : shareController = TextEditingController(text: sharePercentage);

  final String? id;
  String? accountOwnerId;
  String? ownerName; // Populated from selected owner
  final TextEditingController shareController;

  void dispose() {
    shareController.dispose();
  }
}
