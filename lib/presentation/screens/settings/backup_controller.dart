import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/providers/backup_providers.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/use_cases/backup/backup_use_cases.dart';
import 'package:venuebook/domain/entities/backup_record.dart';

class BackupState {
  const BackupState({
    required this.backups,
    required this.isLoading,
    required this.isProcessing,
    this.errorMessage,
  });

  factory BackupState.initial() =>
      const BackupState(backups: [], isLoading: false, isProcessing: false);

  final List<BackupRecord> backups;
  final bool isLoading;
  final bool isProcessing;
  final String? errorMessage;

  BackupRecord? get latestBackup => backups.isEmpty ? null : backups.first;

  BackupState copyWith({
    List<BackupRecord>? backups,
    bool? isLoading,
    bool? isProcessing,
    String? errorMessage,
    bool clearError = false,
  }) {
    return BackupState(
      backups: backups ?? this.backups,
      isLoading: isLoading ?? this.isLoading,
      isProcessing: isProcessing ?? this.isProcessing,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class BackupController extends StateNotifier<BackupState> {
  BackupController({
    required this.getBackupsUseCase,
    required this.createBackupUseCase,
    required this.deleteBackupUseCase,
    required this.restoreBackupUseCase,
  }) : super(BackupState.initial());

  final GetBackupsUseCase getBackupsUseCase;
  final CreateBackupUseCase createBackupUseCase;
  final DeleteBackupUseCase deleteBackupUseCase;
  final RestoreBackupUseCase restoreBackupUseCase;

  bool _loaded = false;

  Future<void> ensureLoaded() async {
    if (_loaded) {
      return;
    }
    await refresh();
    _loaded = true;
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await getBackupsUseCase.execute();
    if (result.isSuccess && result.data != null) {
      state = state.copyWith(
        backups: result.data!,
        isLoading: false,
        isProcessing: false,
      );
    } else {
      state = state.copyWith(
        isLoading: false,
        isProcessing: false,
        errorMessage: result.error,
      );
    }
  }

  Future<UseCaseResult<BackupRecord>> createBackup() async {
    state = state.copyWith(isProcessing: true, clearError: true);
    final result = await createBackupUseCase.execute();
    if (result.isSuccess) {
      await refresh();
    } else {
      state = state.copyWith(isProcessing: false, errorMessage: result.error);
    }
    return result;
  }

  Future<UseCaseResult<void>> deleteBackup(String backupId) async {
    state = state.copyWith(isProcessing: true, clearError: true);
    final result = await deleteBackupUseCase.execute(backupId);
    if (result.isSuccess) {
      await refresh();
    } else {
      state = state.copyWith(isProcessing: false, errorMessage: result.error);
    }
    return result;
  }

  Future<UseCaseResult<void>> restoreBackup({
    String? backupId,
    String? filePath,
  }) async {
    state = state.copyWith(isProcessing: true, clearError: true);
    final result = await restoreBackupUseCase.execute(
      backupId: backupId,
      filePath: filePath,
    );
    if (result.isSuccess) {
      state = state.copyWith(isProcessing: false);
    } else {
      state = state.copyWith(isProcessing: false, errorMessage: result.error);
    }
    return result;
  }

  void dismissError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }
}

final backupControllerProvider =
    StateNotifierProvider<BackupController, BackupState>((ref) {
      final controller = BackupController(
        getBackupsUseCase: ref.watch(getBackupsUseCaseProvider),
        createBackupUseCase: ref.watch(createBackupUseCaseProvider),
        deleteBackupUseCase: ref.watch(deleteBackupUseCaseProvider),
        restoreBackupUseCase: ref.watch(restoreBackupUseCaseProvider),
      );
      Future.microtask(controller.ensureLoaded);
      return controller;
    });
