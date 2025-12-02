import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/use_cases/location/location_use_cases.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/presentation/screens/locations/location_controller.dart';
import 'package:venuebook/presentation/screens/locations/widgets/location_details_panel.dart';
import 'package:venuebook/presentation/screens/locations/widgets/location_form_dialog.dart';
import 'package:venuebook/presentation/screens/location_report/location_report_screen.dart';

/// Mobile-only screen for displaying location details.
///
/// This screen is used on mobile platforms where navigation-based layout
/// is preferred over side-by-side layouts.
class LocationDetailsScreen extends ConsumerWidget {
  const LocationDetailsScreen({
    super.key,
    required this.locationId,
  });

  final String locationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(locationControllerProvider);
    final controller = ref.read(locationControllerProvider.notifier);

    // Find the location by ID
    final location = state.locations.firstWhere(
      (loc) => loc.id == locationId,
      orElse: () => state.locations.first,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(location.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: state.isLoading ? null : () => controller.refresh(),
          ),
        ],
      ),
      body: LocationDetailsPanel(
        location: location,
        isProcessing: state.isSaving,
        onEdit: () => _handleEditLocation(context, controller, location),
        onArchive: () => _handleArchiveLocation(context, controller, location),
        onViewReport: () => _openLocationReport(context, location),
      ),
    );
  }

  Future<void> _handleEditLocation(
    BuildContext context,
    LocationController controller,
    Location location,
  ) async {
    final result = await showLocationFormDialog(
      context: context,
      initialLocation: location,
    );
    if (result == null) {
      return;
    }

    final command = UpdateLocationCommand(
      id: location.id,
      name: result.name,
      description: result.description,
      ownershipShares: result.shares,
      isActive: result.isActive,
    );

    final response = await controller.updateLocation(command);
    _showSnackBarForResult(
      context,
      response,
      successMessage: 'Location updated successfully.',
    );
  }

  Future<void> _handleArchiveLocation(
    BuildContext context,
    LocationController controller,
    Location location,
  ) async {
    final shouldArchive =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Archive location'),
            content: Text(
              'Are you sure you want to archive "${location.name}"? '
              'This hides the location but keeps historical data.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Archive'),
              ),
            ],
          ),
        ) ??
        false;

    if (!shouldArchive) {
      return;
    }

    final response = await controller.deleteLocation(location.id);
    _showSnackBarForResult(
      context,
      response,
      successMessage: 'Location archived.',
    );

    // Navigate back after archiving
    if (context.mounted) {
      Navigator.of(context).pop();
    }
  }

  void _showSnackBarForResult<T>(
    BuildContext context,
    UseCaseResult<T> result, {
    required String successMessage,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    if (result.isSuccess) {
      messenger.showSnackBar(SnackBar(content: Text(successMessage)));
    } else if (result.error != null) {
      messenger.showSnackBar(SnackBar(content: Text(result.error!)));
    }
  }

  Future<void> _openLocationReport(
    BuildContext context,
    Location location,
  ) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LocationReportScreen(initialLocationId: location.id),
      ),
    );
  }
}

