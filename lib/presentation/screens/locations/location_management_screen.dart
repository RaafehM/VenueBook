import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/use_cases/location/location_use_cases.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/presentation/screens/locations/location_controller.dart';
import 'package:venuebook/presentation/screens/locations/location_details_screen.dart';
import 'package:venuebook/presentation/screens/locations/widgets/location_details_panel.dart';
import 'package:venuebook/presentation/screens/locations/widgets/location_form_dialog.dart';
import 'package:venuebook/presentation/screens/locations/widgets/location_list_view.dart';
import 'package:venuebook/presentation/screens/location_report/location_report_screen.dart';
import 'package:venuebook/presentation/shared/platform_utils.dart';
import 'package:venuebook/presentation/screens/shell/shell_drawer_scope.dart';

class LocationManagementScreen extends ConsumerWidget {
  const LocationManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(locationControllerProvider);
    final controller = ref.read(locationControllerProvider.notifier);

    final isMobile = PlatformUtils.isMobilePlatform();
    final drawerScope = ShellDrawerScope.maybeOf(context);
    final showDrawerButton = isMobile && drawerScope != null;

    return Scaffold(
      appBar: AppBar(
        leading: showDrawerButton
            ? IconButton(
                icon: const Icon(Icons.menu),
                tooltip: 'Open navigation',
                onPressed: drawerScope.openDrawer,
              )
            : null,
        title: const Text('Location Management'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: state.isLoading ? null : () => controller.refresh(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: state.isSaving
            ? null
            : () => _handleCreateLocation(context, controller),
        icon: const Icon(Icons.add),
        label: const Text('Add Location'),
      ),
      body: Column(
        children: [
          if (state.errorMessage != null)
            _ErrorBanner(
              message: state.errorMessage!,
              onDismissed: controller.dismissError,
            ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isMobile = PlatformUtils.isMobilePlatform();
                final isWide = constraints.maxWidth >= 900;

                // Mobile: Navigation-based (list only, navigate to details)
                if (isMobile) {
                  return LocationListView(
                    locations: state.locations,
                    isLoading: state.isLoading,
                    selectedLocationId: state.selectedLocationId,
                    onSelect: (locationId) {
                      controller.selectLocation(locationId);
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => LocationDetailsScreen(
                            locationId: locationId,
                          ),
                        ),
                      );
                    },
                    onCreateRequest: () =>
                        _handleCreateLocation(context, controller),
                  );
                }

                // Desktop: Side-by-side layout (unchanged)
                if (isWide) {
                  return Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: LocationListView(
                          locations: state.locations,
                          isLoading: state.isLoading,
                          selectedLocationId: state.selectedLocationId,
                          onSelect: controller.selectLocation,
                          onCreateRequest: () =>
                              _handleCreateLocation(context, controller),
                        ),
                      ),
                      const VerticalDivider(width: 1),
                      Expanded(
                        flex: 3,
                        child: LocationDetailsPanel(
                          location: state.selectedLocation,
                          isProcessing: state.isSaving,
                          onEdit: state.selectedLocation == null
                              ? null
                              : () => _handleEditLocation(
                                  context,
                                  controller,
                                  state.selectedLocation!,
                                ),
                          onArchive: state.selectedLocation == null
                              ? null
                              : () => _handleArchiveLocation(
                                  context,
                                  controller,
                                  state.selectedLocation!,
                                ),
                          onViewReport: state.selectedLocation == null
                              ? null
                              : () => _openLocationReport(
                                  context,
                                  state.selectedLocation!,
                                ),
                        ),
                      ),
                    ],
                  );
                }

                // Desktop narrow: Stacked layout (unchanged)
                return Column(
                  children: [
                    Expanded(
                      child: LocationListView(
                        locations: state.locations,
                        isLoading: state.isLoading,
                        selectedLocationId: state.selectedLocationId,
                        onSelect: controller.selectLocation,
                        onCreateRequest: () =>
                            _handleCreateLocation(context, controller),
                      ),
                    ),
                    Expanded(
                      child: LocationDetailsPanel(
                        location: state.selectedLocation,
                        isProcessing: state.isSaving,
                        isCompact: true,
                        onEdit: state.selectedLocation == null
                            ? null
                            : () => _handleEditLocation(
                                context,
                                controller,
                                state.selectedLocation!,
                              ),
                        onArchive: state.selectedLocation == null
                            ? null
                            : () => _handleArchiveLocation(
                                context,
                                controller,
                                state.selectedLocation!,
                              ),
                        onViewReport: state.selectedLocation == null
                            ? null
                            : () => _openLocationReport(
                                context,
                                state.selectedLocation!,
                              ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleCreateLocation(
    BuildContext context,
    LocationController controller,
  ) async {
    final result = await showLocationFormDialog(context: context);
    if (result == null) {
      return;
    }

    final command = CreateLocationCommand(
      name: result.name,
      description: result.description,
      ownershipShares: result.shares,
    );

    final response = await controller.createLocation(command);
    _showSnackBarForResult(
      context,
      response,
      successMessage: 'Location created successfully.',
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

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onDismissed});

  final String message;
  final VoidCallback onDismissed;

  @override
  Widget build(BuildContext context) {
    return MaterialBanner(
      backgroundColor: Theme.of(context).colorScheme.errorContainer,
      content: Text(
        message,
        style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
      ),
      actions: [
        TextButton(onPressed: onDismissed, child: const Text('DISMISS')),
      ],
    );
  }
}
