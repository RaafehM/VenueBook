import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/providers/data_refresh_provider.dart';
import 'package:venuebook/application/providers/location_providers.dart';
import 'package:venuebook/application/providers/report_providers.dart';
import 'package:venuebook/application/use_cases/reports/location_report_use_case.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/repositories/location_repository.dart';
import 'package:venuebook/presentation/widgets/filters/date_range_filter_chip.dart';
import 'package:venuebook/presentation/shared/calendar_period_utils.dart';

class LocationReportState {
  const LocationReportState({
    required this.isLoading,
    required this.locations,
    required this.selectedLocationId,
    required this.filterStart,
    required this.filterEnd,
    this.report,
    this.errorMessage,
  });

  factory LocationReportState.initial() {
    final now = DateTime.now();
    return LocationReportState(
      isLoading: false,
      locations: const [],
      selectedLocationId: null,
      filterStart: rangeStartUtc(startOfCurrentMonth(now)),
      filterEnd: rangeEndUtc(endOfCurrentMonth(now)),
    );
  }

  final bool isLoading;
  final List<Location> locations;
  final String? selectedLocationId;
  final DateTime? filterStart;
  final DateTime? filterEnd;
  final LocationReport? report;
  final String? errorMessage;

  bool get hasLocations => locations.isNotEmpty;

  Location? get selectedLocation {
    if (!hasLocations || selectedLocationId == null) {
      return null;
    }
    return locations.firstWhere(
      (location) => location.id == selectedLocationId,
      orElse: () => locations.first,
    );
  }

  DateTimeRange get localRange =>
      resolveLocalRange(filterStart, filterEnd, fallbackDays: 30);

  LocationReportState copyWith({
    bool? isLoading,
    List<Location>? locations,
    String? selectedLocationId,
    DateTime? filterStart,
    DateTime? filterEnd,
    LocationReport? report,
    bool clearReport = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return LocationReportState(
      isLoading: isLoading ?? this.isLoading,
      locations: locations ?? this.locations,
      selectedLocationId: selectedLocationId ?? this.selectedLocationId,
      filterStart: filterStart ?? this.filterStart,
      filterEnd: filterEnd ?? this.filterEnd,
      report: clearReport ? null : (report ?? this.report),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class LocationReportController extends StateNotifier<LocationReportState> {
  LocationReportController({
    required this.getLocationReportUseCase,
    required this.locationRepository,
    this.initialLocationId,
  }) : super(LocationReportState.initial());

  final GetLocationReportUseCase getLocationReportUseCase;
  final LocationRepository locationRepository;
  final String? initialLocationId;

  bool _initialized = false;
  bool _refreshInProgress = false;

  Future<void> ensureLoaded() async {
    if (_initialized) {
      return;
    }
    await _loadLocations();
    _initialized = true;
  }

  Future<void> refresh() async {
    if (_refreshInProgress) {
      return;
    }
    final locationId = state.selectedLocationId;
    if (locationId == null) {
      // "All Locations" selected - load aggregate report
      await _refreshForAllLocations();
      return;
    }
    await _refreshForSelection(locationId);
  }

  Future<void> applyDateRange(DateTimeRange range) async {
    state = state.copyWith(
      filterStart: rangeStartUtc(range.start),
      filterEnd: rangeEndUtc(range.end),
    );
    await refresh();
  }

  Future<void> setLocation(String? locationId) async {
    final normalized = _normalize(locationId);
    // Handle "All Locations" special value
    if (normalized == '__ALL_LOCATIONS__') {
      state = state.copyWith(selectedLocationId: null);
      await refresh();
      return;
    }
    if (normalized == state.selectedLocationId) {
      return;
    }
    state = state.copyWith(selectedLocationId: normalized);
    if (normalized == null) {
      state = state.copyWith(clearReport: true);
      return;
    }
    await refresh();
  }

  void resetFilters() {
    final initial = LocationReportState.initial();
    state = state.copyWith(
      filterStart: initial.filterStart,
      filterEnd: initial.filterEnd,
    );
    Future.microtask(refresh);
  }

  void dismissError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  Future<void> _loadLocations() async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearReport: true,
    );
    try {
      final locations = await locationRepository.fetchLocations(
        includeInactive: true,
      );
      final selection = _resolveSelection(
        locations,
        state.selectedLocationId ?? initialLocationId,
      );
      state = state.copyWith(
        locations: locations,
        selectedLocationId: selection,
      );
      if (selection == null) {
        // "All Locations" selected - load aggregate report
        await _refreshForAllLocations();
        return;
      }
      await _refreshForSelection(selection);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load locations. Please try again.',
      );
    }
  }

  Future<void> _refreshForSelection(String locationId) async {
    if (_refreshInProgress) {
      return;
    }
    _refreshInProgress = true;
    state = state.copyWith(isLoading: true, clearError: true);
    final start = state.filterStart!;
    final end = state.filterEnd!;
    final result = await getLocationReportUseCase.execute(
      locationId: locationId,
      start: start,
      end: end,
    );
    if (result.isSuccess) {
      state = state.copyWith(isLoading: false, report: result.data);
    } else {
      state = state.copyWith(isLoading: false, errorMessage: result.error);
    }
    _refreshInProgress = false;
  }

  Future<void> _refreshForAllLocations() async {
    if (_refreshInProgress) {
      return;
    }
    _refreshInProgress = true;
    state = state.copyWith(isLoading: true, clearError: true);
    final start = state.filterStart!;
    final end = state.filterEnd!;
    final result = await getLocationReportUseCase.execute(
      locationId: null, // null means all locations
      start: start,
      end: end,
    );
    if (result.isSuccess) {
      state = state.copyWith(isLoading: false, report: result.data);
    } else {
      state = state.copyWith(isLoading: false, errorMessage: result.error);
    }
    _refreshInProgress = false;
  }

  String? _resolveSelection(List<Location> locations, String? preferredId) {
    if (locations.isEmpty) {
      return null;
    }
    if (preferredId != null &&
        locations.any((location) => location.id == preferredId)) {
      return preferredId;
    }
    return locations.first.id;
  }

  String? _normalize(String? value) {
    if (value == null) {
      return null;
    }
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    return trimmed;
  }
}

final locationReportControllerProvider =
    StateNotifierProvider.family<
      LocationReportController,
      LocationReportState,
      String?
    >((ref, initialLocationId) {
      final controller = LocationReportController(
        getLocationReportUseCase: ref.watch(getLocationReportUseCaseProvider),
        locationRepository: ref.watch(locationRepositoryProvider),
        initialLocationId: initialLocationId,
      );
      Future.microtask(controller.ensureLoaded);
      ref.listen<DataRefreshEvent?>(dataRefreshProvider, (_, event) {
        if (event == null || !controller.mounted) {
          return;
        }
        if (event.topic == DataRefreshTopic.sales ||
            event.topic == DataRefreshTopic.expenses ||
            event.topic == DataRefreshTopic.locations) {
          controller.refresh();
        }
      });
      return controller;
    });
