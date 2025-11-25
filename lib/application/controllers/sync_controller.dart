import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/domain/repositories/app_settings_repository.dart';
import 'package:venuebook/infrastructure/sync/drive_remote_data_source.dart';
import 'package:venuebook/infrastructure/sync/drive_sync_service.dart';

class SyncState {
  const SyncState({
    required this.isEnabled,
    required this.isSigningIn,
    required this.isSyncing,
    this.lastSyncedAt,
    this.remoteMetadata,
    this.statusMessage,
    this.errorMessage,
    this.pendingConflict,
  });

  factory SyncState.initial() =>
      const SyncState(isEnabled: false, isSigningIn: false, isSyncing: false);

  final bool isEnabled;
  final bool isSigningIn;
  final bool isSyncing;
  final DateTime? lastSyncedAt;
  final DriveFileMetadata? remoteMetadata;
  final String? statusMessage;
  final String? errorMessage;
  final DriveFileMetadata? pendingConflict;

  SyncState copyWith({
    bool? isEnabled,
    bool? isSigningIn,
    bool? isSyncing,
    DateTime? lastSyncedAt,
    DriveFileMetadata? remoteMetadata,
    String? statusMessage,
    String? errorMessage,
    bool clearError = false,
    DriveFileMetadata? pendingConflict,
    bool clearConflict = false,
  }) {
    return SyncState(
      isEnabled: isEnabled ?? this.isEnabled,
      isSigningIn: isSigningIn ?? this.isSigningIn,
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      remoteMetadata: remoteMetadata ?? this.remoteMetadata,
      statusMessage: statusMessage ?? this.statusMessage,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      pendingConflict: clearConflict
          ? null
          : (pendingConflict ?? this.pendingConflict),
    );
  }
}

class SyncController extends StateNotifier<SyncState> {
  SyncController({
    required this.syncService,
    required this.remoteDataSource,
    required this.settingsRepository,
  }) : super(SyncState.initial()) {
    _restore();
  }

  final DriveSyncService syncService;
  final DriveRemoteDataSource remoteDataSource;
  final AppSettingsRepository settingsRepository;

  static const _enabledKey = 'cloud_sync_enabled';
  static const _lastSyncKey = 'cloud_sync_last_sync_at';

  Future<void> _restore() async {
    final enabledValue = await settingsRepository.read(_enabledKey);
    final enabled = enabledValue == 'true';
    final lastSyncValue = await settingsRepository.read(_lastSyncKey);
    final lastSync = lastSyncValue == null || lastSyncValue.isEmpty
        ? null
        : DateTime.tryParse(lastSyncValue);
    final remote = enabled ? await syncService.fetchRemoteMetadata() : null;
    state = state.copyWith(
      isEnabled: enabled,
      lastSyncedAt: lastSync,
      remoteMetadata: remote,
      clearError: true,
    );
  }

  Future<UseCaseResult<void>> enableSync() async {
    state = state.copyWith(isSigningIn: true, clearError: true);
    try {
      await remoteDataSource.signIn();
      await settingsRepository.upsert(_enabledKey, 'true');
      final remoteMetadata = await syncService.fetchRemoteMetadata();
      if (remoteMetadata != null) {
        state = state.copyWith(
          isEnabled: true,
          isSigningIn: false,
          remoteMetadata: remoteMetadata,
          pendingConflict: remoteMetadata,
          statusMessage: 'Cloud backup found. Choose how to continue.',
        );
        return UseCaseResult.success(null);
      }
      final summary = await syncService.uploadLatest();
      await _persistLastSync(summary.syncedAt);
      state = state.copyWith(
        isEnabled: true,
        isSigningIn: false,
        lastSyncedAt: summary.syncedAt,
        remoteMetadata: summary.metadata,
        statusMessage: 'Uploaded latest data to Google Drive.',
      );
      return UseCaseResult.success(null);
    } catch (error) {
      state = state.copyWith(
        isSigningIn: false,
        errorMessage: 'Failed to enable sync: $error',
      );
      await settingsRepository.upsert(_enabledKey, 'false');
      return UseCaseResult.failure('Failed to enable sync.');
    }
  }

  Future<UseCaseResult<void>> disableSync() async {
    try {
      await remoteDataSource.signOut();
    } catch (_) {
      // ignore sign out errors
    }
    await settingsRepository.upsert(_enabledKey, 'false');
    await settingsRepository.upsert(_lastSyncKey, '');
    state = state.copyWith(
      isEnabled: false,
      statusMessage: 'Cloud sync disabled.',
      clearConflict: true,
    );
    return UseCaseResult.success(null);
  }

  Future<UseCaseResult<void>> syncNow({
    DriveSyncDirection direction = DriveSyncDirection.upload,
  }) async {
    if (!state.isEnabled) {
      return UseCaseResult.failure('Enable sync before syncing.');
    }
    state = state.copyWith(isSyncing: true, clearError: true);
    try {
      final summary = direction == DriveSyncDirection.upload
          ? await syncService.uploadLatest()
          : await syncService.downloadLatest(await _requireRemoteMetadata());
      await _persistLastSync(summary.syncedAt);
      state = state.copyWith(
        isSyncing: false,
        lastSyncedAt: summary.syncedAt,
        remoteMetadata: summary.metadata,
        statusMessage: direction == DriveSyncDirection.upload
            ? 'Uploaded local data to Drive.'
            : 'Latest cloud backup restored locally.',
        clearConflict: direction == DriveSyncDirection.download,
      );
      return UseCaseResult.success(null);
    } catch (error) {
      state = state.copyWith(
        isSyncing: false,
        errorMessage: 'Sync failed: $error',
      );
      return UseCaseResult.failure('Sync failed.');
    }
  }

  Future<UseCaseResult<void>> resolveConflict(
    DriveSyncDirection direction,
  ) async {
    if (state.pendingConflict == null) {
      return UseCaseResult.success(null);
    }
    state = state.copyWith(isSyncing: true, clearError: true);
    try {
      final summary = direction == DriveSyncDirection.upload
          ? await syncService.uploadLatest()
          : await syncService.downloadLatest(
              state.pendingConflict ?? await _requireRemoteMetadata(),
            );
      await _persistLastSync(summary.syncedAt);
      state = state.copyWith(
        isSyncing: false,
        lastSyncedAt: summary.syncedAt,
        remoteMetadata: summary.metadata,
        clearConflict: true,
        statusMessage: direction == DriveSyncDirection.upload
            ? 'Local data uploaded to Drive.'
            : 'Cloud backup restored locally.',
      );
      return UseCaseResult.success(null);
    } catch (error) {
      state = state.copyWith(
        isSyncing: false,
        errorMessage: 'Conflict resolution failed: $error',
      );
      return UseCaseResult.failure('Conflict resolution failed.');
    }
  }

  Future<void> _persistLastSync(DateTime timestamp) async {
    await settingsRepository.upsert(_lastSyncKey, timestamp.toIso8601String());
  }

  Future<DriveFileMetadata> _requireRemoteMetadata() async {
    final remote =
        state.remoteMetadata ?? await syncService.fetchRemoteMetadata();
    if (remote == null) {
      throw StateError('No cloud backup available.');
    }
    return remote;
  }
}
