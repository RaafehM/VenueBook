import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/providers/account_owner_providers.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/use_cases/owner_withdrawal/owner_withdrawal_use_cases.dart';
import 'package:venuebook/application/providers/data_refresh_provider.dart';
import 'package:venuebook/domain/entities/owner_withdrawal.dart';
import 'package:venuebook/domain/repositories/account_owner_repository.dart';
import 'package:venuebook/presentation/widgets/filters/date_range_filter_chip.dart';
import 'package:venuebook/presentation/shared/calendar_period_utils.dart';

class OwnerWithdrawalsState {
  const OwnerWithdrawalsState({
    required this.withdrawals,
    required this.isLoading,
    required this.isSaving,
    required this.ownerNames,
    this.errorMessage,
    this.filterStart,
    this.filterEnd,
    this.ownerId,
  });

  factory OwnerWithdrawalsState.initial() {
    final now = DateTime.now();
    return OwnerWithdrawalsState(
      withdrawals: const [],
      isLoading: false,
      isSaving: false,
      ownerNames: const {},
      filterStart: rangeStartUtc(startOfCurrentMonth(now)),
      filterEnd: rangeEndUtc(endOfCurrentMonth(now)),
    );
  }

  final List<OwnerWithdrawal> withdrawals;
  final bool isLoading;
  final bool isSaving;
  final Map<String, String> ownerNames;
  final String? errorMessage;
  final DateTime? filterStart;
  final DateTime? filterEnd;
  final String? ownerId;

  Map<String, double> get totalsByOwner {
    final totals = <String, double>{};
    for (final withdrawal in withdrawals) {
      totals.update(
        withdrawal.accountOwnerId,
        (value) => value + withdrawal.amount,
        ifAbsent: () => withdrawal.amount,
      );
    }
    return totals;
  }

  OwnerWithdrawalsState copyWith({
    List<OwnerWithdrawal>? withdrawals,
    bool? isLoading,
    bool? isSaving,
    Map<String, String>? ownerNames,
    String? errorMessage,
    bool clearError = false,
    DateTime? filterStart,
    DateTime? filterEnd,
    String? ownerId,
  }) {
    return OwnerWithdrawalsState(
      withdrawals: withdrawals ?? this.withdrawals,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      ownerNames: ownerNames ?? this.ownerNames,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      filterStart: filterStart ?? this.filterStart,
      filterEnd: filterEnd ?? this.filterEnd,
      ownerId: ownerId ?? this.ownerId,
    );
  }

  String? ownerNameFor(String id) => ownerNames[id];
}

class OwnerWithdrawalsController extends StateNotifier<OwnerWithdrawalsState> {
  OwnerWithdrawalsController({
    required this.createOwnerWithdrawalUseCase,
    required this.updateOwnerWithdrawalUseCase,
    required this.deleteOwnerWithdrawalUseCase,
    required this.getWithdrawalsByDateRangeUseCase,
    required this.accountOwnerRepository,
    required this.dataRefreshNotifier,
  }) : super(OwnerWithdrawalsState.initial());

  final CreateOwnerWithdrawalUseCase createOwnerWithdrawalUseCase;
  final UpdateOwnerWithdrawalUseCase updateOwnerWithdrawalUseCase;
  final DeleteOwnerWithdrawalUseCase deleteOwnerWithdrawalUseCase;
  final GetWithdrawalsByDateRangeUseCase getWithdrawalsByDateRangeUseCase;
  final AccountOwnerRepository accountOwnerRepository;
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
    final now = DateTime.now();
    final start = state.filterStart ?? rangeStartUtc(now);
    final end = state.filterEnd ?? rangeEndUtc(now);
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await getWithdrawalsByDateRangeUseCase.execute(
      start: start,
      end: end,
      ownerId: state.ownerId,
    );
    if (result.isSuccess) {
      final owners = await accountOwnerRepository.fetchOwners(
        includeInactive: true,
      );
      // Sort withdrawals chronologically (newest first)
      final sortedWithdrawals = List<OwnerWithdrawal>.from(result.data!)
        ..sort((a, b) => b.withdrawalDate.compareTo(a.withdrawalDate));
      state = state.copyWith(
        withdrawals: sortedWithdrawals,
        ownerNames: {for (final owner in owners) owner.id: owner.name},
        isLoading: false,
        isSaving: false,
      );
    } else {
      state = state.copyWith(
        isLoading: false,
        isSaving: false,
        errorMessage: result.error,
      );
    }
  }

  Future<UseCaseResult<OwnerWithdrawal>> createWithdrawal(
    OwnerWithdrawalInput input,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await createOwnerWithdrawalUseCase.execute(input);
    if (result.isSuccess) {
      dataRefreshNotifier.emit(DataRefreshTopic.withdrawals);
      await refresh();
    } else {
      state = state.copyWith(isSaving: false, errorMessage: result.error);
    }
    return result;
  }

  Future<UseCaseResult<OwnerWithdrawal>> updateWithdrawal(
    String id,
    OwnerWithdrawalInput input,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await updateOwnerWithdrawalUseCase.execute(
      withdrawalId: id,
      input: input,
    );
    if (result.isSuccess) {
      dataRefreshNotifier.emit(DataRefreshTopic.withdrawals);
      await refresh();
    } else {
      state = state.copyWith(isSaving: false, errorMessage: result.error);
    }
    return result;
  }

  Future<UseCaseResult<void>> deleteWithdrawal(String id) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await deleteOwnerWithdrawalUseCase.execute(id);
    if (result.isSuccess) {
      dataRefreshNotifier.emit(DataRefreshTopic.withdrawals);
      await refresh();
    } else {
      state = state.copyWith(isSaving: false, errorMessage: result.error);
    }
    return result;
  }

  void setFilters({DateTime? start, DateTime? end, String? ownerId}) {
    state = state.copyWith(
      filterStart: start ?? state.filterStart,
      filterEnd: end ?? state.filterEnd,
      ownerId: ownerId ?? state.ownerId,
    );
  }

  void dismissError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }
}

final ownerWithdrawalsControllerProvider =
    StateNotifierProvider<OwnerWithdrawalsController, OwnerWithdrawalsState>((
      ref,
    ) {
      final controller = OwnerWithdrawalsController(
        createOwnerWithdrawalUseCase: ref.watch(
          createOwnerWithdrawalUseCaseProvider,
        ),
        updateOwnerWithdrawalUseCase: ref.watch(
          updateOwnerWithdrawalUseCaseProvider,
        ),
        deleteOwnerWithdrawalUseCase: ref.watch(
          deleteOwnerWithdrawalUseCaseProvider,
        ),
        getWithdrawalsByDateRangeUseCase: ref.watch(
          getWithdrawalsByDateRangeUseCaseProvider,
        ),
        accountOwnerRepository: ref.watch(accountOwnerRepositoryProvider),
        dataRefreshNotifier: ref.read(dataRefreshProvider.notifier),
      );
      Future.microtask(controller.ensureLoaded);
      ref.listen<DataRefreshEvent?>(dataRefreshProvider, (_, event) {
        if (event == null || !controller.mounted) {
          return;
        }
        if (event.topic == DataRefreshTopic.owners) {
          controller.refresh();
        }
      });
      return controller;
    });
