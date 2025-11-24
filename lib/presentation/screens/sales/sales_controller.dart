import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/providers/location_providers.dart';
import 'package:venuebook/application/providers/sale_providers.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/use_cases/sale/sale_use_cases.dart';
import 'package:venuebook/domain/entities/sale.dart';
import 'package:venuebook/domain/repositories/location_repository.dart';

class SalesState {
  const SalesState({
    required this.sales,
    required this.isLoading,
    required this.isSaving,
    required this.locationNames,
    this.errorMessage,
    this.filterStart,
    this.filterEnd,
    this.locationId,
  });

  factory SalesState.initial() => SalesState(
    sales: const [],
    isLoading: false,
    isSaving: false,
    locationNames: const {},
    filterStart: DateTime.now().toUtc().subtract(const Duration(days: 7)),
    filterEnd: DateTime.now().toUtc(),
  );

  final List<Sale> sales;
  final bool isLoading;
  final bool isSaving;
  final Map<String, String> locationNames;
  final String? errorMessage;
  final DateTime? filterStart;
  final DateTime? filterEnd;
  final String? locationId;

  SalesState copyWith({
    List<Sale>? sales,
    bool? isLoading,
    bool? isSaving,
    Map<String, String>? locationNames,
    String? errorMessage,
    bool clearError = false,
    DateTime? filterStart,
    DateTime? filterEnd,
    String? locationId,
  }) {
    return SalesState(
      sales: sales ?? this.sales,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      locationNames: locationNames ?? this.locationNames,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      filterStart: filterStart ?? this.filterStart,
      filterEnd: filterEnd ?? this.filterEnd,
      locationId: locationId ?? this.locationId,
    );
  }

  String? locationNameFor(String id) => locationNames[id];
}

class SalesController extends StateNotifier<SalesState> {
  SalesController({
    required this.createSaleUseCase,
    required this.updateSaleUseCase,
    required this.deleteSaleUseCase,
    required this.getSalesByDateRangeUseCase,
    required this.locationRepository,
  }) : super(SalesState.initial());

  final CreateSaleUseCase createSaleUseCase;
  final UpdateSaleUseCase updateSaleUseCase;
  final DeleteSaleUseCase deleteSaleUseCase;
  final GetSalesByDateRangeUseCase getSalesByDateRangeUseCase;
  final LocationRepository locationRepository;

  bool _loaded = false;

  Future<void> ensureLoaded() async {
    if (!_loaded) {
      await refresh();
      _loaded = true;
    }
  }

  Future<void> refresh() async {
    final start = state.filterStart ?? DateTime.now().toUtc();
    final end = state.filterEnd ?? DateTime.now().toUtc();
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await getSalesByDateRangeUseCase.execute(
      start: start,
      end: end,
      locationId: state.locationId,
    );
    if (result.isSuccess) {
      final locations = await locationRepository.fetchLocations(
        includeInactive: true,
      );
      final names = {
        for (final location in locations) location.id: location.name,
      };
      state = state.copyWith(
        sales: result.data!,
        isLoading: false,
        isSaving: false,
        locationNames: names,
      );
    } else {
      state = state.copyWith(
        isLoading: false,
        isSaving: false,
        errorMessage: result.error,
      );
    }
  }

  Future<UseCaseResult<Sale>> createSale(SaleInput input) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await createSaleUseCase.execute(input);
    if (result.isSuccess) {
      await refresh();
    } else {
      state = state.copyWith(isSaving: false, errorMessage: result.error);
    }
    return result;
  }

  Future<UseCaseResult<Sale>> updateSale(String id, SaleInput input) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await updateSaleUseCase.execute(saleId: id, input: input);
    if (result.isSuccess) {
      await refresh();
    } else {
      state = state.copyWith(isSaving: false, errorMessage: result.error);
    }
    return result;
  }

  Future<UseCaseResult<void>> deleteSale(String id) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await deleteSaleUseCase.execute(id);
    if (result.isSuccess) {
      await refresh();
    } else {
      state = state.copyWith(isSaving: false, errorMessage: result.error);
    }
    return result;
  }

  void setFilters({DateTime? start, DateTime? end, String? locationId}) {
    state = state.copyWith(
      filterStart: start ?? state.filterStart,
      filterEnd: end ?? state.filterEnd,
      locationId: locationId ?? state.locationId,
    );
  }

  void dismissError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }
}

final salesControllerProvider =
    StateNotifierProvider<SalesController, SalesState>((ref) {
      final controller = SalesController(
        createSaleUseCase: ref.watch(createSaleUseCaseProvider),
        updateSaleUseCase: ref.watch(updateSaleUseCaseProvider),
        deleteSaleUseCase: ref.watch(deleteSaleUseCaseProvider),
        getSalesByDateRangeUseCase: ref.watch(
          getSalesByDateRangeUseCaseProvider,
        ),
        locationRepository: ref.watch(locationRepositoryProvider),
      );
      Future.microtask(controller.ensureLoaded);
      return controller;
    });
