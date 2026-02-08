import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/providers/expense_providers.dart';
import 'package:venuebook/application/providers/data_refresh_provider.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/use_cases/expense_type/expense_type_use_cases.dart';
import 'package:venuebook/domain/entities/expense_type.dart';

class ExpenseTypesState {
  const ExpenseTypesState({
    required this.types,
    required this.isLoading,
    required this.isSaving,
    this.errorMessage,
    this.selectedTypeId,
  });

  factory ExpenseTypesState.initial() => const ExpenseTypesState(
        types: [],
        isLoading: false,
        isSaving: false,
      );

  final List<ExpenseType> types;
  final bool isLoading;
  final bool isSaving;
  final String? errorMessage;
  final String? selectedTypeId;

  ExpenseType? get selectedType {
    if (types.isEmpty) {
      return null;
    }
    if (selectedTypeId == null) {
      return types.first;
    }
    return types.firstWhere(
      (type) => type.id == selectedTypeId,
      orElse: () => types.first,
    );
  }

  ExpenseTypesState copyWith({
    List<ExpenseType>? types,
    bool? isLoading,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
    String? selectedTypeId,
    bool retainSelection = false,
  }) {
    return ExpenseTypesState(
      types: types ?? this.types,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      selectedTypeId: retainSelection
          ? this.selectedTypeId
          : (selectedTypeId ?? this.selectedTypeId),
    );
  }
}

class ExpenseTypesController extends StateNotifier<ExpenseTypesState> {
  ExpenseTypesController({
    required this.getExpenseTypesUseCase,
    required this.createExpenseTypeUseCase,
    required this.updateExpenseTypeUseCase,
    required this.archiveExpenseTypeUseCase,
    required this.dataRefreshNotifier,
  }) : super(ExpenseTypesState.initial());

  final GetExpenseTypesUseCase getExpenseTypesUseCase;
  final CreateExpenseTypeUseCase createExpenseTypeUseCase;
  final UpdateExpenseTypeUseCase updateExpenseTypeUseCase;
  final ArchiveExpenseTypeUseCase archiveExpenseTypeUseCase;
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
    final result = await getExpenseTypesUseCase.execute(includeInactive: true);
    if (result.isSuccess) {
      final types = result.data!;
      final selectedId = _resolveSelection(types, state.selectedTypeId);
      state = state.copyWith(
        types: types,
        selectedTypeId: selectedId,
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

  Future<UseCaseResult<ExpenseType>> createType(
    CreateExpenseTypeCommand command,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await createExpenseTypeUseCase.execute(command);
    if (result.isSuccess) {
      await _refreshAndSelect(result.data!.id);
      dataRefreshNotifier.emit(DataRefreshTopic.expenseTypes);
    } else {
      state = state.copyWith(isSaving: false, errorMessage: result.error);
    }
    return result;
  }

  Future<UseCaseResult<ExpenseType>> updateType(
    UpdateExpenseTypeCommand command,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await updateExpenseTypeUseCase.execute(command);
    if (result.isSuccess) {
      await _refreshAndSelect(command.id);
      dataRefreshNotifier.emit(DataRefreshTopic.expenseTypes);
    } else {
      state = state.copyWith(isSaving: false, errorMessage: result.error);
    }
    return result;
  }

  Future<UseCaseResult<void>> archiveType(String id) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await archiveExpenseTypeUseCase.execute(id);
    if (result.isSuccess) {
      await _refreshAndSelect(null);
      dataRefreshNotifier.emit(DataRefreshTopic.expenseTypes);
    } else {
      state = state.copyWith(isSaving: false, errorMessage: result.error);
    }
    return result;
  }

  void selectType(String id) {
    if (state.selectedTypeId == id) {
      return;
    }
    state = state.copyWith(selectedTypeId: id);
  }

  void dismissError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  Future<void> _refreshAndSelect(String? preferredId) async {
    final result = await getExpenseTypesUseCase.execute(includeInactive: true);
    if (result.isSuccess) {
      final types = result.data!;
      final resolved = _resolveSelection(types, preferredId);
      state = state.copyWith(
        types: types,
        selectedTypeId: resolved,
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

  String? _resolveSelection(List<ExpenseType> types, String? preferredId) {
    if (types.isEmpty) {
      return null;
    }
    if (preferredId != null &&
        types.any((type) => type.id == preferredId)) {
      return preferredId;
    }
    if (state.selectedTypeId != null &&
        types.any((type) => type.id == state.selectedTypeId)) {
      return state.selectedTypeId;
    }
    return types.first.id;
  }
}

final expenseTypesControllerProvider =
    StateNotifierProvider<ExpenseTypesController, ExpenseTypesState>((ref) {
  final controller = ExpenseTypesController(
    getExpenseTypesUseCase: ref.watch(getExpenseTypesUseCaseProvider),
    createExpenseTypeUseCase: ref.watch(createExpenseTypeUseCaseProvider),
    updateExpenseTypeUseCase: ref.watch(updateExpenseTypeUseCaseProvider),
    archiveExpenseTypeUseCase: ref.watch(archiveExpenseTypeUseCaseProvider),
    dataRefreshNotifier: ref.read(dataRefreshProvider.notifier),
  );
  Future.microtask(controller.ensureLoaded);
  return controller;
});

