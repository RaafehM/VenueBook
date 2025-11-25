import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/controllers/sync_controller.dart';
import 'package:venuebook/application/providers/app_settings_providers.dart';
import 'package:venuebook/application/providers/backup_providers.dart';
import 'package:venuebook/infrastructure/sync/drive_remote_data_source.dart';
import 'package:venuebook/infrastructure/sync/drive_sync_service.dart';
import 'package:venuebook/infrastructure/sync/google_auth_storage.dart';
import 'package:venuebook/infrastructure/sync/google_drive_remote_data_source.dart';

final driveRemoteDataSourceProvider = Provider<DriveRemoteDataSource>((ref) {
  final repository = ref.watch(appSettingsRepositoryProvider);
  return GoogleDriveRemoteDataSource(
    clientId: null,
    authStorage: GoogleAuthStorage(repository),
  );
});

final driveSyncServiceProvider = Provider<DriveSyncService>((ref) {
  return DriveSyncService(
    backupService: ref.watch(backupServiceProvider),
    remoteDataSource: ref.watch(driveRemoteDataSourceProvider),
  );
});

final syncControllerProvider = StateNotifierProvider<SyncController, SyncState>(
  (ref) {
    return SyncController(
      syncService: ref.watch(driveSyncServiceProvider),
      remoteDataSource: ref.watch(driveRemoteDataSourceProvider),
      settingsRepository: ref.watch(appSettingsRepositoryProvider),
    );
  },
);
