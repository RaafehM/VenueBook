import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/providers/account_owner_providers.dart';
import 'package:venuebook/application/providers/data_refresh_provider.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/use_cases/account_owner/account_owner_use_cases.dart';
import 'package:venuebook/domain/entities/account_owner.dart';

class AccountOwnersState {
  const AccountOwnersState({
    required this.owners,
    required this.isLoading,
    required this.isSaving,
    this.errorMessage,
    this.selectedOwnerId,
  });

  factory AccountOwnersState.initial() =>
      const AccountOwnersState(owners: [], isLoading: false, isSaving: false);

  final List<AccountOwner> owners;
  final bool isLoading;
  final bool isSaving;
  final String? errorMessage;
  final String? selectedOwnerId;

  AccountOwner? get selectedOwner {
    if (owners.isEmpty) {
      return null;
    }
    if (selectedOwnerId == null) {
      return owners.first;
    }
    return owners.firstWhere(
      (owner) => owner.id == selectedOwnerId,
      orElse: () => owners.first,
    );
  }

  AccountOwnersState copyWith({
    List<AccountOwner>? owners,
    bool? isLoading,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
    String? selectedOwnerId,
    bool retainSelection = false,
  }) {
    return AccountOwnersState(
      owners: owners ?? this.owners,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      selectedOwnerId: retainSelection
          ? this.selectedOwnerId
          : (selectedOwnerId ?? this.selectedOwnerId),
    );
  }
}

class AccountOwnersController extends StateNotifier<AccountOwnersState> {
  AccountOwnersController({
    required this.getAccountOwnersUseCase,
    required this.createAccountOwnerUseCase,
    required this.updateAccountOwnerUseCase,
    required this.archiveAccountOwnerUseCase,
    required this.dataRefreshNotifier,
  }) : super(AccountOwnersState.initial());

  final GetAccountOwnersUseCase getAccountOwnersUseCase;
  final CreateAccountOwnerUseCase createAccountOwnerUseCase;
  final UpdateAccountOwnerUseCase updateAccountOwnerUseCase;
  final ArchiveAccountOwnerUseCase archiveAccountOwnerUseCase;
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
    final result = await getAccountOwnersUseCase.execute(includeInactive: true);
    if (result.isSuccess) {
      final owners = result.data!;
      final selectedId = _resolveSelection(owners, state.selectedOwnerId);
      state = state.copyWith(
        owners: owners,
        selectedOwnerId: selectedId,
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

  Future<UseCaseResult<AccountOwner>> createOwner(
    CreateAccountOwnerCommand command,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await createAccountOwnerUseCase.execute(command);
    if (result.isSuccess) {
      await _refreshAndSelect(result.data!.id);
      dataRefreshNotifier.emit(DataRefreshTopic.owners);
    } else {
      state = state.copyWith(isSaving: false, errorMessage: result.error);
    }
    return result;
  }

  Future<UseCaseResult<AccountOwner>> updateOwner(
    UpdateAccountOwnerCommand command,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await updateAccountOwnerUseCase.execute(command);
    if (result.isSuccess) {
      await _refreshAndSelect(command.id);
      dataRefreshNotifier.emit(DataRefreshTopic.owners);
    } else {
      state = state.copyWith(isSaving: false, errorMessage: result.error);
    }
    return result;
  }

  Future<UseCaseResult<void>> archiveOwner(String id) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await archiveAccountOwnerUseCase.execute(id);
    if (result.isSuccess) {
      await _refreshAndSelect(null);
      dataRefreshNotifier.emit(DataRefreshTopic.owners);
    } else {
      state = state.copyWith(isSaving: false, errorMessage: result.error);
    }
    return result;
  }

  void selectOwner(String id) {
    if (state.selectedOwnerId == id) {
      return;
    }
    state = state.copyWith(selectedOwnerId: id);
  }

  void dismissError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  Future<void> _refreshAndSelect(String? preferredId) async {
    final result = await getAccountOwnersUseCase.execute(includeInactive: true);
    if (result.isSuccess) {
      final owners = result.data!;
      final resolved = _resolveSelection(owners, preferredId);
      state = state.copyWith(
        owners: owners,
        selectedOwnerId: resolved,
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

  String? _resolveSelection(List<AccountOwner> owners, String? preferredId) {
    if (owners.isEmpty) {
      return null;
    }
    if (preferredId != null && owners.any((owner) => owner.id == preferredId)) {
      return preferredId;
    }
    if (state.selectedOwnerId != null &&
        owners.any((owner) => owner.id == state.selectedOwnerId)) {
      return state.selectedOwnerId;
    }
    return owners.first.id;
  }
}

final accountOwnersControllerProvider =
    StateNotifierProvider<AccountOwnersController, AccountOwnersState>((ref) {
      final controller = AccountOwnersController(
        getAccountOwnersUseCase: ref.watch(getAccountOwnersUseCaseProvider),
        createAccountOwnerUseCase: ref.watch(createAccountOwnerUseCaseProvider),
        updateAccountOwnerUseCase: ref.watch(updateAccountOwnerUseCaseProvider),
        archiveAccountOwnerUseCase: ref.watch(
          archiveAccountOwnerUseCaseProvider,
        ),
        dataRefreshNotifier: ref.read(dataRefreshProvider.notifier),
      );
      Future.microtask(controller.ensureLoaded);
      return controller;
    });
