import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/providers/sales_category_providers.dart';
import 'package:venuebook/application/providers/data_refresh_provider.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/use_cases/sales_category/sales_category_use_cases.dart';
import 'package:venuebook/domain/entities/sales_category.dart';

class SalesCategoriesState {
  const SalesCategoriesState({
    required this.categories,
    required this.isLoading,
    required this.isSaving,
    this.errorMessage,
    this.selectedCategoryId,
  });

  factory SalesCategoriesState.initial() => const SalesCategoriesState(
        categories: [],
        isLoading: false,
        isSaving: false,
      );

  final List<SalesCategory> categories;
  final bool isLoading;
  final bool isSaving;
  final String? errorMessage;
  final String? selectedCategoryId;

  SalesCategory? get selectedCategory {
    if (categories.isEmpty) {
      return null;
    }
    if (selectedCategoryId == null) {
      return categories.first;
    }
    return categories.firstWhere(
      (category) => category.id == selectedCategoryId,
      orElse: () => categories.first,
    );
  }

  SalesCategoriesState copyWith({
    List<SalesCategory>? categories,
    bool? isLoading,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
    String? selectedCategoryId,
    bool retainSelection = false,
  }) {
    return SalesCategoriesState(
      categories: categories ?? this.categories,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      selectedCategoryId: retainSelection
          ? this.selectedCategoryId
          : (selectedCategoryId ?? this.selectedCategoryId),
    );
  }
}

class SalesCategoriesController
    extends StateNotifier<SalesCategoriesState> {
  SalesCategoriesController({
    required this.getSalesCategoriesUseCase,
    required this.createSalesCategoryUseCase,
    required this.updateSalesCategoryUseCase,
    required this.archiveSalesCategoryUseCase,
    required this.dataRefreshNotifier,
  }) : super(SalesCategoriesState.initial());

  final GetSalesCategoriesUseCase getSalesCategoriesUseCase;
  final CreateSalesCategoryUseCase createSalesCategoryUseCase;
  final UpdateSalesCategoryUseCase updateSalesCategoryUseCase;
  final ArchiveSalesCategoryUseCase archiveSalesCategoryUseCase;
  final DataRefreshNotifier dataRefreshNotifier;

  bool _loaded = false;

  Future<void> ensureLoaded() async {
    if (_loaded) {
      return;
    }
    _loaded = true;
    await refresh();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result =
        await getSalesCategoriesUseCase.execute(includeInactive: true);
    if (result.isSuccess) {
      final categories = result.data!;
      final selectedId = _resolveSelection(categories, state.selectedCategoryId);
      state = state.copyWith(
        categories: categories,
        selectedCategoryId: selectedId,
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

  Future<UseCaseResult<SalesCategory>> createCategory(
    CreateSalesCategoryCommand command,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await createSalesCategoryUseCase.execute(command);
    if (result.isSuccess) {
      await _refreshAndSelect(result.data!.id);
      dataRefreshNotifier.emit(DataRefreshTopic.salesCategories);
    } else {
      state = state.copyWith(isSaving: false, errorMessage: result.error);
    }
    return result;
  }

  Future<UseCaseResult<SalesCategory>> updateCategory(
    UpdateSalesCategoryCommand command,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await updateSalesCategoryUseCase.execute(command);
    if (result.isSuccess) {
      await _refreshAndSelect(command.id);
      dataRefreshNotifier.emit(DataRefreshTopic.salesCategories);
    } else {
      state = state.copyWith(isSaving: false, errorMessage: result.error);
    }
    return result;
  }

  Future<UseCaseResult<void>> archiveCategory(String id) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await archiveSalesCategoryUseCase.execute(id);
    if (result.isSuccess) {
      await _refreshAndSelect(null);
      dataRefreshNotifier.emit(DataRefreshTopic.salesCategories);
    } else {
      state = state.copyWith(isSaving: false, errorMessage: result.error);
    }
    return result;
  }

  void selectCategory(String id) {
    if (state.selectedCategoryId == id) {
      return;
    }
    state = state.copyWith(selectedCategoryId: id);
  }

  void dismissError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  Future<void> _refreshAndSelect(String? preferredId) async {
    final result =
        await getSalesCategoriesUseCase.execute(includeInactive: true);
    if (result.isSuccess) {
      final categories = result.data!;
      final resolved = _resolveSelection(categories, preferredId);
      state = state.copyWith(
        categories: categories,
        selectedCategoryId: resolved,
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

  String? _resolveSelection(
    List<SalesCategory> categories,
    String? preferredId,
  ) {
    if (categories.isEmpty) {
      return null;
    }
    if (preferredId != null &&
        categories.any((category) => category.id == preferredId)) {
      return preferredId;
    }
    if (state.selectedCategoryId != null &&
        categories.any(
          (category) => category.id == state.selectedCategoryId,
        )) {
      return state.selectedCategoryId;
    }
    return categories.first.id;
  }
}

final salesCategoriesControllerProvider =
    StateNotifierProvider<SalesCategoriesController, SalesCategoriesState>(
  (ref) {
    final controller = SalesCategoriesController(
      getSalesCategoriesUseCase: ref.watch(getSalesCategoriesUseCaseProvider),
      createSalesCategoryUseCase: ref.watch(createSalesCategoryUseCaseProvider),
      updateSalesCategoryUseCase: ref.watch(updateSalesCategoryUseCaseProvider),
      archiveSalesCategoryUseCase:
          ref.watch(archiveSalesCategoryUseCaseProvider),
      dataRefreshNotifier: ref.read(dataRefreshProvider.notifier),
    );
    Future.microtask(controller.ensureLoaded);
    return controller;
  },
);

