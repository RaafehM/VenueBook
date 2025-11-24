import 'package:uuid/uuid.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/services/backup_service.dart';
import 'package:venuebook/domain/entities/backup_record.dart';
import 'package:venuebook/domain/repositories/backup_repository.dart';

class CreateBackupUseCase {
  CreateBackupUseCase({
    required this.backupRepository,
    required this.backupService,
    String Function()? idGenerator,
  }) : _idGenerator = idGenerator ?? const Uuid().v4;

  final BackupRepository backupRepository;
  final BackupService backupService;
  final String Function() _idGenerator;

  Future<UseCaseResult<BackupRecord>> execute({
    String backupType = 'manual',
  }) async {
    try {
      final summary = await backupService.createBackup(backupType: backupType);
      final record = BackupRecord(
        id: _idGenerator(),
        backupPath: summary.filePath,
        backupDate: summary.createdAt,
        fileSize: summary.fileSize,
        backupType: backupType,
      );
      await backupRepository.create(record);
      return UseCaseResult.success(record);
    } catch (_) {
      return UseCaseResult.failure(
        'Unable to create a backup right now. Please try again.',
      );
    }
  }
}

class GetBackupsUseCase {
  GetBackupsUseCase({required this.backupRepository});

  final BackupRepository backupRepository;

  Future<UseCaseResult<List<BackupRecord>>> execute() async {
    try {
      final backups = await backupRepository.fetchAll();
      return UseCaseResult.success(backups);
    } catch (_) {
      return UseCaseResult.failure('Unable to load backups. Please try again.');
    }
  }
}

class DeleteBackupUseCase {
  DeleteBackupUseCase({
    required this.backupRepository,
    required this.backupService,
  });

  final BackupRepository backupRepository;
  final BackupService backupService;

  Future<UseCaseResult<void>> execute(String backupId) async {
    try {
      final record = await backupRepository.fetchById(backupId);
      if (record == null) {
        return UseCaseResult.failure('Backup not found.');
      }
      await backupService.deleteBackupFile(record.backupPath);
      await backupRepository.delete(backupId);
      return UseCaseResult.success(null);
    } catch (_) {
      return UseCaseResult.failure(
        'Unable to delete the backup. Please try again.',
      );
    }
  }
}

class RestoreBackupUseCase {
  RestoreBackupUseCase({
    required this.backupRepository,
    required this.backupService,
  });

  final BackupRepository backupRepository;
  final BackupService backupService;

  Future<UseCaseResult<void>> execute({
    String? backupId,
    String? filePath,
  }) async {
    if ((backupId == null && filePath == null) ||
        (backupId != null && filePath != null)) {
      return UseCaseResult.failure(
        'Specify a backup entry or provide a file path.',
      );
    }

    try {
      final path = filePath ?? await _resolvePathFromId(backupId!);
      if (path == null) {
        return UseCaseResult.failure('Backup not found.');
      }
      await backupService.restoreFromFile(path);
      return UseCaseResult.success(null);
    } catch (_) {
      return UseCaseResult.failure(
        'Unable to restore from the selected backup.',
      );
    }
  }

  Future<String?> _resolvePathFromId(String backupId) async {
    final record = await backupRepository.fetchById(backupId);
    return record?.backupPath;
  }
}
