import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/providers/location_providers.dart';
import 'package:venuebook/application/providers/data_refresh_provider.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/use_cases/location/location_use_cases.dart';
import 'package:venuebook/domain/entities/location.dart';

class LocationState {
  const LocationState({
    required this.locations,
    required this.isLoading,
    required this.isSaving,
    this.errorMessage,
    this.selectedLocationId,
  });

  factory LocationState.initial() =>
      const LocationState(locations: [], isLoading: false, isSaving: false);

  final List<Location> locations;
  final bool isLoading;
  final bool isSaving;
  final String? errorMessage;
  final String? selectedLocationId;

  Location? get selectedLocation {
    if (locations.isEmpty) {
      return null;
    }
    if (selectedLocationId == null) {
      return locations.first;
    }
    return locations.firstWhere(
      (location) => location.id == selectedLocationId,
      orElse: () => locations.first,
    );
  }

  LocationState copyWith({
    List<Location>? locations,
    bool? isLoading,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
    String? selectedLocationId,
    bool retainSelection = false,
  }) {
    return LocationState(
      locations: locations ?? this.locations,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      selectedLocationId: retainSelection
          ? this.selectedLocationId
          : (selectedLocationId ?? this.selectedLocationId),
    );
  }
}

class LocationController extends StateNotifier<LocationState> {
  LocationController({
    required this.getLocationsUseCase,
    required this.createLocationUseCase,
    required this.updateLocationUseCase,
    required this.deleteLocationUseCase,
    required this.dataRefreshNotifier,
  }) : super(LocationState.initial());

  final GetLocationsUseCase getLocationsUseCase;
  final CreateLocationUseCase createLocationUseCase;
  final UpdateLocationUseCase updateLocationUseCase;
  final DeleteLocationUseCase deleteLocationUseCase;
  final DataRefreshNotifier dataRefreshNotifier;

  bool _hasLoaded = false;

  Future<void> loadLocations() async {
    if (state.isLoading || _hasLoaded) {
      return;
    }
    _hasLoaded = true;
    await refresh();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    final result = await getLocationsUseCase.execute();
    _applyListResult(result);
  }

  void selectLocation(String locationId) {
    if (state.selectedLocationId == locationId) {
      return;
    }
    state = state.copyWith(
      selectedLocationId: locationId,
      retainSelection: false,
    );
  }

  Future<UseCaseResult<Location>> createLocation(
    CreateLocationCommand command,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await createLocationUseCase.execute(command);
    if (result.isSuccess) {
      await _refreshAndSelect(result.data!.id);
      dataRefreshNotifier.emit(DataRefreshTopic.locations);
    } else {
      state = state.copyWith(isSaving: false, errorMessage: result.error);
    }
    return result;
  }

  Future<UseCaseResult<Location>> updateLocation(
    UpdateLocationCommand command,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await updateLocationUseCase.execute(command);
    if (result.isSuccess) {
      await _refreshAndSelect(command.id);
      dataRefreshNotifier.emit(DataRefreshTopic.locations);
    } else {
      state = state.copyWith(isSaving: false, errorMessage: result.error);
    }
    return result;
  }

  Future<UseCaseResult<void>> deleteLocation(String id) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await deleteLocationUseCase.execute(id);
    if (result.isSuccess) {
      await _refreshAndSelect(null);
      dataRefreshNotifier.emit(DataRefreshTopic.locations);
    } else {
      state = state.copyWith(isSaving: false, errorMessage: result.error);
    }
    return result;
  }

  Future<void> _refreshAndSelect(String? preferredId) async {
    final result = await getLocationsUseCase.execute();
    _applyListResult(result, preferredId: preferredId);
  }

  void dismissError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  void _applyListResult(
    UseCaseResult<List<Location>> result, {
    String? preferredId,
  }) {
    if (result.isSuccess) {
      final locations = result.data!;
      final selectedId = _resolveSelection(locations, preferredId);
      state = state.copyWith(
        locations: locations,
        selectedLocationId: selectedId,
        isLoading: false,
        isSaving: false,
        clearError: true,
      );
    } else {
      state = state.copyWith(
        isLoading: false,
        isSaving: false,
        errorMessage: result.error,
      );
    }
  }

  String? _resolveSelection(List<Location> locations, String? preferredId) {
    if (locations.isEmpty) {
      return null;
    }
    if (preferredId != null &&
        locations.any((location) => location.id == preferredId)) {
      return preferredId;
    }
    if (state.selectedLocationId != null &&
        locations.any((location) => location.id == state.selectedLocationId)) {
      return state.selectedLocationId;
    }
    return locations.first.id;
  }
}

final locationControllerProvider =
    StateNotifierProvider<LocationController, LocationState>((ref) {
      final controller = LocationController(
        getLocationsUseCase: ref.watch(getLocationsUseCaseProvider),
        createLocationUseCase: ref.watch(createLocationUseCaseProvider),
        updateLocationUseCase: ref.watch(updateLocationUseCaseProvider),
        deleteLocationUseCase: ref.watch(deleteLocationUseCaseProvider),
        dataRefreshNotifier: ref.read(dataRefreshProvider.notifier),
      );
      Future.microtask(() => controller.loadLocations());
      return controller;
    });
