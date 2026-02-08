import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/providers/location_providers.dart';
import 'package:venuebook/application/use_cases/export/export_use_cases.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/presentation/screens/export/export_controller.dart';
import 'package:venuebook/presentation/widgets/filters/date_range_filter_chip.dart';

class ExportScreen extends ConsumerWidget {
  const ExportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(exportControllerProvider);
    final controller = ref.watch(exportControllerProvider.notifier);
    final locationsAsync = ref.watch(getLocationsUseCaseProvider).execute(
          includeInactive: true,
        );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Export Data'),
      ),
      body: Column(
        children: [
          if (state.errorMessage != null)
            _ErrorBanner(
              message: state.errorMessage!,
              onDismissed: controller.dismissError,
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Export Options',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _ExportTypeSelector(
                    selectedType: state.selectedExportType,
                    onChanged: controller.setExportType,
                  ),
                  const SizedBox(height: 24),
                  _FormatSelector(
                    selectedFormat: state.selectedFormat,
                    onChanged: controller.setFormat,
                  ),
                  const SizedBox(height: 24),
                  DateRangeFilterChip(
                    label: 'Date Range',
                    range: state.localRange,
                    onRangeChanged: (range) async {
                      controller.setDateRange(range);
                    },
                  ),
                  const SizedBox(height: 24),
                  FutureBuilder(
                    future: locationsAsync,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const CircularProgressIndicator();
                      }
                      if (snapshot.hasError || !snapshot.hasData) {
                        return const SizedBox.shrink();
                      }
                      final result = snapshot.data!;
                      if (!result.isSuccess) {
                        return const SizedBox.shrink();
                      }
                      final locations = result.data ?? [];
                      return _LocationSelector(
                        locations: locations,
                        selectedLocationId: state.selectedLocationId,
                        onChanged: controller.setLocation,
                      );
                    },
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: state.isExporting
                          ? null
                          : () async {
                              await controller.export();
                              if (context.mounted && state.errorMessage == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Export completed successfully!'),
                                  ),
                                );
                              }
                            },
                      icon: state.isExporting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.download),
                      label: Text(
                        state.isExporting ? 'Exporting...' : 'Export',
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({
    required this.message,
    required this.onDismissed,
  });

  final String message;
  final VoidCallback onDismissed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(
              Icons.error_outline,
              color: Theme.of(context).colorScheme.onErrorContainer,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
              ),
            ),
            IconButton(
              icon: Icon(
                Icons.close,
                color: Theme.of(context).colorScheme.onErrorContainer,
              ),
              onPressed: onDismissed,
              tooltip: 'Dismiss',
            ),
          ],
        ),
      ),
    );
  }
}

class _ExportTypeSelector extends StatelessWidget {
  const _ExportTypeSelector({
    required this.selectedType,
    required this.onChanged,
  });

  final ExportType? selectedType;
  final ValueChanged<ExportType> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Export Type',
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        SegmentedButton<ExportType>(
          segments: const [
            ButtonSegment(
              value: ExportType.sales,
              label: Text('Sales'),
              icon: Icon(Icons.shopping_cart),
            ),
            ButtonSegment(
              value: ExportType.expenses,
              label: Text('Expenses'),
              icon: Icon(Icons.receipt),
            ),
            ButtonSegment(
              value: ExportType.complete,
              label: Text('Complete Report'),
              icon: Icon(Icons.description),
            ),
          ],
          selected: selectedType != null ? {selectedType!} : {},
          onSelectionChanged: (selection) {
            if (selection.isNotEmpty) {
              onChanged(selection.first);
            }
          },
        ),
      ],
    );
  }
}

class _FormatSelector extends StatelessWidget {
  const _FormatSelector({
    required this.selectedFormat,
    required this.onChanged,
  });

  final ExportFormat? selectedFormat;
  final ValueChanged<ExportFormat> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'File Format',
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        SegmentedButton<ExportFormat>(
          segments: const [
            ButtonSegment(
              value: ExportFormat.csv,
              label: Text('CSV'),
            ),
            ButtonSegment(
              value: ExportFormat.excel,
              label: Text('Excel'),
            ),
          ],
          selected: selectedFormat != null ? {selectedFormat!} : {},
          onSelectionChanged: (selection) {
            if (selection.isNotEmpty) {
              onChanged(selection.first);
            }
          },
        ),
      ],
    );
  }
}

class _LocationSelector extends StatelessWidget {
  const _LocationSelector({
    required this.locations,
    required this.selectedLocationId,
    required this.onChanged,
  });

  final List<Location> locations;
  final String? selectedLocationId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    if (locations.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Location (Optional)',
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: 300,
          child: DropdownButtonFormField<String?>(
            initialValue: selectedLocationId,
            decoration: const InputDecoration(
              labelText: 'Filter by location',
              hintText: 'All locations',
            ),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('All locations'),
              ),
              ...locations.map(
                (location) => DropdownMenuItem<String?>(
                  value: location.id,
                  child: Text(location.name),
                ),
              ),
            ],
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

