import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/providers/attachment_providers.dart';
import 'package:venuebook/application/providers/expense_providers.dart';
import 'package:venuebook/application/providers/location_providers.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/use_cases/attachment/attachment_use_cases.dart';
import 'package:venuebook/application/use_cases/expense/expense_use_cases.dart';
import 'package:venuebook/application/providers/data_refresh_provider.dart';
import 'package:venuebook/application/services/app_logger.dart';
import 'package:venuebook/domain/entities/attachment.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/repositories/expense_type_repository.dart';
import 'package:venuebook/domain/repositories/location_repository.dart';
import 'package:venuebook/presentation/widgets/filters/date_range_filter_chip.dart';
import 'package:venuebook/presentation/shared/sort_direction.dart';
import 'package:venuebook/presentation/screens/expenses/widgets/expenses_form_dialog.dart';
import 'package:venuebook/presentation/widgets/attachments/attachment_draft.dart';
import 'package:venuebook/presentation/shared/calendar_period_utils.dart';

class ExpensesState {
  const ExpensesState({
    required this.expenses,
    required this.isLoading,
    required this.isSaving,
    required this.isPaging,
    required this.hasMore,
    required this.locationNames,
    required this.expenseTypeNames,
    required this.sortDirection,
    this.groupByType = false,
    this.errorMessage,
    this.filterStart,
    this.filterEnd,
    this.locationId,
    this.expenseTypeId,
  });

  factory ExpensesState.initial() {
    final now = DateTime.now();
    return ExpensesState(
      expenses: const [],
      isLoading: false,
      isSaving: false,
      isPaging: false,
      hasMore: false,
      locationNames: const {},
      expenseTypeNames: const {},
      sortDirection: SortDirection.descending,
      groupByType: false,
      filterStart: rangeStartUtc(startOfCurrentMonth(now)),
      filterEnd: rangeEndUtc(endOfCurrentMonth(now)),
    );
  }

  final List<Expense> expenses;
  final bool isLoading;
  final bool isSaving;
  final bool isPaging;
  final bool hasMore;
  final Map<String, String> locationNames;
  final Map<String, String> expenseTypeNames;
  final SortDirection sortDirection;
  final bool groupByType;
  final String? errorMessage;
  final DateTime? filterStart;
  final DateTime? filterEnd;
  final String? locationId;
  final String? expenseTypeId;

  ExpensesState copyWith({
    List<Expense>? expenses,
    bool? isLoading,
    bool? isSaving,
    bool? isPaging,
    bool? hasMore,
    Map<String, String>? locationNames,
    Map<String, String>? expenseTypeNames,
    SortDirection? sortDirection,
    bool? groupByType,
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
      isPaging: isPaging ?? this.isPaging,
      hasMore: hasMore ?? this.hasMore,
      locationNames: locationNames ?? this.locationNames,
      expenseTypeNames: expenseTypeNames ?? this.expenseTypeNames,
      sortDirection: sortDirection ?? this.sortDirection,
      groupByType: groupByType ?? this.groupByType,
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
    required this.dataRefreshNotifier,
    required this.createAttachmentUseCase,
    required this.deleteAttachmentsForReferenceUseCase,
  }) : super(ExpensesState.initial());

  final CreateExpenseUseCase createExpenseUseCase;
  final UpdateExpenseUseCase updateExpenseUseCase;
  final DeleteExpenseUseCase deleteExpenseUseCase;
  final GetExpensesByDateRangeUseCase getExpensesByDateRangeUseCase;
  final LocationRepository locationRepository;
  final ExpenseTypeRepository expenseTypeRepository;
  final DataRefreshNotifier dataRefreshNotifier;
  final CreateAttachmentUseCase createAttachmentUseCase;
  final DeleteAttachmentsForReferenceUseCase
  deleteAttachmentsForReferenceUseCase;

  bool _loaded = false;
  static const _pageSize = 50;
  int _nextOffset = 0;

  Future<void> ensureLoaded() async {
    if (!_loaded) {
      await refresh();
      _loaded = true;
    }
  }

  Future<void> refresh() async {
    final now = DateTime.now();
    final start = state.filterStart ?? rangeStartUtc(now);
    final end = state.filterEnd ?? rangeEndUtc(now);
    _nextOffset = 0;
    state = state.copyWith(
      isLoading: true,
      isPaging: false,
      hasMore: false,
      clearError: true,
    );
    final result = await getExpensesByDateRangeUseCase.execute(
      start: start,
      end: end,
      locationId: state.locationId,
      expenseTypeId: state.expenseTypeId,
      limit: _pageSize,
      offset: 0,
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
      final fetched = result.data!;
      _nextOffset = fetched.length;
      final hasMore = fetched.length == _pageSize;
      state = state.copyWith(
        expenses: _sortExpenses(fetched),
        isLoading: false,
        isSaving: false,
        isPaging: false,
        hasMore: hasMore,
        locationNames: locationNames,
        expenseTypeNames: typeNames,
      );
    } else {
      _logFailure('refresh', result.error ?? 'Unknown error');
      state = state.copyWith(
        isLoading: false,
        isSaving: false,
        isPaging: false,
        errorMessage: result.error,
      );
    }
  }

  Future<void> loadMore() async {
    if (state.isPaging || !state.hasMore) {
      return;
    }
    state = state.copyWith(isPaging: true);
    final now = DateTime.now();
    final start = state.filterStart ?? rangeStartUtc(now);
    final end = state.filterEnd ?? rangeEndUtc(now);
    final result = await getExpensesByDateRangeUseCase.execute(
      start: start,
      end: end,
      locationId: state.locationId,
      expenseTypeId: state.expenseTypeId,
      limit: _pageSize,
      offset: _nextOffset,
    );
    if (!result.isSuccess) {
      _logFailure('loadMore', result.error ?? 'Unknown error');
      state = state.copyWith(isPaging: false, errorMessage: result.error);
      return;
    }
    final fetched = result.data!;
    _nextOffset += fetched.length;
    final hasMore = fetched.length == _pageSize;
    final combined = [...state.expenses, ...fetched];
    state = state.copyWith(
      expenses: _sortExpenses(combined),
      isPaging: false,
      hasMore: hasMore,
    );
  }

  Future<UseCaseResult<Expense>> createExpense(
    ExpenseFormResult submission,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await createExpenseUseCase.execute(submission.input);
    if (result.isSuccess) {
      final attachmentError = await _saveAttachments(
        result.data!,
        submission.attachments,
      );
      if (attachmentError != null) {
        state = state.copyWith(errorMessage: attachmentError);
      }
      dataRefreshNotifier.emit(DataRefreshTopic.expenses);
      await refresh();
    } else {
      _logFailure('createExpense', result.error ?? 'Unknown error');
      state = state.copyWith(isSaving: false, errorMessage: result.error);
    }
    return result;
  }

  Future<UseCaseResult<Expense>> updateExpense(
    String id,
    ExpenseFormResult submission,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await updateExpenseUseCase.execute(
      expenseId: id,
      input: submission.input,
    );
    if (result.isSuccess) {
      final attachmentError = await _saveAttachments(
        result.data!,
        submission.attachments,
      );
      if (attachmentError != null) {
        state = state.copyWith(errorMessage: attachmentError);
      }
      dataRefreshNotifier.emit(DataRefreshTopic.expenses);
      await refresh();
    } else {
      _logFailure('updateExpense', result.error ?? 'Unknown error');
      state = state.copyWith(isSaving: false, errorMessage: result.error);
    }
    return result;
  }

  Future<UseCaseResult<void>> deleteExpense(String id) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await deleteExpenseUseCase.execute(id);
    if (result.isSuccess) {
      await deleteAttachmentsForReferenceUseCase.execute(
        referenceType: AttachmentReferenceType.expense,
        referenceId: id,
      );
      dataRefreshNotifier.emit(DataRefreshTopic.expenses);
      await refresh();
    } else {
      _logFailure('deleteExpense', result.error ?? 'Unknown error');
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

  void setSortDirection(SortDirection direction) {
    if (state.sortDirection == direction) {
      return;
    }
    final sorted = _sortExpenses(state.expenses, direction: direction);
    state = state.copyWith(sortDirection: direction, expenses: sorted);
  }

  void toggleGrouping(bool value) {
    state = state.copyWith(groupByType: value);
  }

  void dismissError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  void _logFailure(String operation, String message) {
    AppLogger.error('ExpensesController $operation failed: $message');
  }

  List<Expense> _sortExpenses(
    List<Expense> expenses, {
    SortDirection? direction,
  }) {
    final effectiveDirection = direction ?? state.sortDirection;
    final sorted = [...expenses]
      ..sort((a, b) {
        final dateCompare = b.transactionDate.compareTo(a.transactionDate);
        if (dateCompare != 0) {
          return dateCompare;
        }
        return b.createdAt.compareTo(a.createdAt);
      });
    if (effectiveDirection == SortDirection.ascending) {
      return sorted.reversed.toList(growable: false);
    }
    return sorted;
  }

  Future<String?> _saveAttachments(
    Expense expense,
    List<AttachmentDraft> attachments,
  ) async {
    if (attachments.isEmpty) {
      return null;
    }
    for (final draft in attachments) {
      final result = await createAttachmentUseCase.execute(
        AttachmentFileInput(
          referenceType: AttachmentReferenceType.expense,
          referenceId: expense.id,
          originalFileName: draft.fileName,
          mimeType: draft.mimeType,
          bytes: draft.bytes,
        ),
      );
      if (!result.isSuccess) {
        return result.error ?? 'Failed to save attachment.';
      }
    }
    return null;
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
        dataRefreshNotifier: ref.read(dataRefreshProvider.notifier),
        createAttachmentUseCase: ref.watch(createAttachmentUseCaseProvider),
        deleteAttachmentsForReferenceUseCase: ref.watch(
          deleteAttachmentsForReferenceUseCaseProvider,
        ),
      );
      Future.microtask(controller.ensureLoaded);
      ref.listen<DataRefreshEvent?>(dataRefreshProvider, (_, event) {
        if (event == null || !controller.mounted) {
          return;
        }
        switch (event.topic) {
          case DataRefreshTopic.locations:
          case DataRefreshTopic.expenseTypes:
            controller.refresh();
            break;
          default:
            break;
        }
      });
      return controller;
    });
