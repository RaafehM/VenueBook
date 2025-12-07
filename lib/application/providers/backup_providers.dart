import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/services/backup_service.dart';
import 'package:venuebook/application/use_cases/backup/backup_use_cases.dart';
import 'package:venuebook/domain/repositories/backup_repository.dart';
import 'package:venuebook/infrastructure/backup/sqlite_backup_service.dart';
import 'package:venuebook/infrastructure/database/sqlite_backup_repository.dart';

import 'location_providers.dart';

final backupRepositoryProvider = Provider<BackupRepository>((ref) {
  final database = ref.watch(databaseProvider);
  return SqliteBackupRepository(database);
});

final backupServiceProvider = Provider<BackupService>((ref) {
  final database = ref.watch(databaseProvider);
  return SqliteBackupService(database: database);
});

final createBackupUseCaseProvider = Provider<CreateBackupUseCase>((ref) {
  return CreateBackupUseCase(
    backupRepository: ref.watch(backupRepositoryProvider),
    backupService: ref.watch(backupServiceProvider),
  );
});

final getBackupsUseCaseProvider = Provider<GetBackupsUseCase>((ref) {
  return GetBackupsUseCase(
    backupRepository: ref.watch(backupRepositoryProvider),
    backupService: ref.watch(backupServiceProvider),
  );
});

final deleteBackupUseCaseProvider = Provider<DeleteBackupUseCase>((ref) {
  return DeleteBackupUseCase(
    backupRepository: ref.watch(backupRepositoryProvider),
    backupService: ref.watch(backupServiceProvider),
  );
});

final restoreBackupUseCaseProvider = Provider<RestoreBackupUseCase>((ref) {
  return RestoreBackupUseCase(
    backupRepository: ref.watch(backupRepositoryProvider),
    backupService: ref.watch(backupServiceProvider),
  );
});
