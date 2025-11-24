import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/providers/expense_providers.dart';
import 'package:venuebook/application/providers/location_providers.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/use_cases/expense/expense_use_cases.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/repositories/expense_type_repository.dart';
import 'package:venuebook/domain/repositories/location_repository.dart';

class ExpensesState {
  const ExpensesState({
    required this.expenses,
    required this.isLoading,
    required this.isSaving,
    required this.locationNames,
    required this.expenseTypeNames,
    this.errorMessage,
    this.filterStart,
    this.filterEnd,
    this.locationId,
    this.expenseTypeId,
  });

  factory ExpensesState.initial() => ExpensesState(
    expenses: const [],
    isLoading: false,
    isSaving: false,
    locationNames: const {},
    expenseTypeNames: const {},
    filterStart: DateTime.now().toUtc().subtract(const Duration(days: 7)),
    filterEnd: DateTime.now().toUtc(),
  );

  final List<Expense> expenses;
  final bool isLoading;
  final bool isSaving;
  final Map<String, String> locationNames;
  final Map<String, String> expenseTypeNames;
  final String? errorMessage;
  final DateTime? filterStart;
  final DateTime? filterEnd;
  final String? locationId;
  final String? expenseTypeId;

  ExpensesState copyWith({
    List<Expense>? expenses,
    bool? isLoading,
    bool? isSaving,
    Map<String, String>? locationNames,
    Map<String, String>? expenseTypeNames,
    String? errorMessage,
    bool clearError = false,
    DateTime? filterStart,
    DateTime? filterEnd,
    String? locationId,
    String? expenseTypeId,
  }) {
    return ExpensesState(
      expenses: expenses ?? this.expenses,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      locationNames: locationNames ?? this.locationNames,
      expenseTypeNames: expenseTypeNames ?? this.expenseTypeNames,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      filterStart: filterStart ?? this.filterStart,
      filterEnd: filterEnd ?? this.filterEnd,
      locationId: locationId ?? this.locationId,
      expenseTypeId: expenseTypeId ?? this.expenseTypeId,
    );
  }

  String? locationNameFor(String id) => locationNames[id];

  String? expenseTypeNameFor(String id) => expenseTypeNames[id];
}

class ExpensesController extends StateNotifier<ExpensesState> {
  ExpensesController({
    required this.createExpenseUseCase,
    required this.updateExpenseUseCase,
    required this.deleteExpenseUseCase,
    required this.getExpensesByDateRangeUseCase,
    required this.locationRepository,
    required this.expenseTypeRepository,
  }) : super(ExpensesState.initial());

  final CreateExpenseUseCase createExpenseUseCase;
  final UpdateExpenseUseCase updateExpenseUseCase;
  final DeleteExpenseUseCase deleteExpenseUseCase;
  final GetExpensesByDateRangeUseCase getExpensesByDateRangeUseCase;
  final LocationRepository locationRepository;
  final ExpenseTypeRepository expenseTypeRepository;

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
    final result = await getExpensesByDateRangeUseCase.execute(
      start: start,
      end: end,
      locationId: state.locationId,
      expenseTypeId: state.expenseTypeId,
    );
    if (result.isSuccess) {
      final locationsFuture = locationRepository.fetchLocations(
        includeInactive: true,
      );
      final typesFuture = expenseTypeRepository.fetchTypes(
        includeInactive: false,
      );
      final locations = await locationsFuture;
      final types = await typesFuture;
      final locationNames = {
        for (final location in locations) location.id: location.name,
      };
      final typeNames = {for (final type in types) type.id: type.name};
      state = state.copyWith(
        expenses: result.data!,
        isLoading: false,
        isSaving: false,
        locationNames: locationNames,
        expenseTypeNames: typeNames,
      );
    } else {
      state = state.copyWith(
        isLoading: false,
        isSaving: false,
        errorMessage: result.error,
      );
    }
  }

  Future<UseCaseResult<Expense>> createExpense(ExpenseInput input) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await createExpenseUseCase.execute(input);
    if (result.isSuccess) {
      await refresh();
    } else {
      state = state.copyWith(isSaving: false, errorMessage: result.error);
    }
    return result;
  }

  Future<UseCaseResult<Expense>> updateExpense(
    String id,
    ExpenseInput input,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await updateExpenseUseCase.execute(
      expenseId: id,
      input: input,
    );
    if (result.isSuccess) {
      await refresh();
    } else {
      state = state.copyWith(isSaving: false, errorMessage: result.error);
    }
    return result;
  }

  Future<UseCaseResult<void>> deleteExpense(String id) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await deleteExpenseUseCase.execute(id);
    if (result.isSuccess) {
      await refresh();
    } else {
      state = state.copyWith(isSaving: false, errorMessage: result.error);
    }
    return result;
  }

  void setFilters({
    DateTime? start,
    DateTime? end,
    String? locationId,
    String? expenseTypeId,
  }) {
    state = state.copyWith(
      filterStart: start ?? state.filterStart,
      filterEnd: end ?? state.filterEnd,
      locationId: locationId ?? state.locationId,
      expenseTypeId: expenseTypeId ?? state.expenseTypeId,
    );
  }

  void dismissError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }
}

final expensesControllerProvider =
    StateNotifierProvider<ExpensesController, ExpensesState>((ref) {
      final controller = ExpensesController(
        createExpenseUseCase: ref.watch(createExpenseUseCaseProvider),
        updateExpenseUseCase: ref.watch(updateExpenseUseCaseProvider),
        deleteExpenseUseCase: ref.watch(deleteExpenseUseCaseProvider),
        getExpensesByDateRangeUseCase: ref.watch(
          getExpensesByDateRangeUseCaseProvider,
        ),
        locationRepository: ref.watch(locationRepositoryProvider),
        expenseTypeRepository: ref.watch(expenseTypeRepositoryProvider),
      );
      Future.microtask(controller.ensureLoaded);
      return controller;
    });
