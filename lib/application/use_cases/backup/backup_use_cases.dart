import 'dart:io';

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
  GetBackupsUseCase({
    required this.backupRepository,
    required this.backupService,
  });

  final BackupRepository backupRepository;
  final BackupService backupService;

  Future<UseCaseResult<List<BackupRecord>>> execute() async {
    try {
      // Get backups from database
      final dbBackups = await backupRepository.fetchAll();
      
      // Scan backup directory for files not in database
      final scannedPaths = await backupService.scanBackupDirectory();
      
      // Create a set of known backup paths from database
      final knownPaths = dbBackups.map((b) => b.backupPath).toSet();
      
      // Create BackupRecord entries for scanned files not in database
      final scannedBackups = <BackupRecord>[];
      for (final path in scannedPaths) {
        if (!knownPaths.contains(path)) {
          try {
            final file = File(path);
            if (await file.exists()) {
              final stat = await file.stat();
              // Extract timestamp from filename if possible, otherwise use file modification time
              DateTime backupDate;
              try {
                // Try to parse timestamp from filename: venuebook-backup-YYYY-MM-DDTHH-MM-SS-sssZ.db
                final fileName = path.split('/').last;
                if (fileName.startsWith('venuebook-backup-') && fileName.endsWith('.db')) {
                  // Extract the timestamp part: YYYY-MM-DDTHH-MM-SS-sssZ
                  final timestampPart = fileName.substring(
                    'venuebook-backup-'.length,
                    fileName.length - 3, // Remove '.db'
                  );
                  // Replace hyphens in time part with colons: YYYY-MM-DDTHH:MM:SS.sssZ
                  final parts = timestampPart.split('T');
                  if (parts.length == 2) {
                    final datePart = parts[0];
                    final timePart = parts[1].replaceAll('-', ':');
                    final timestampStr = '$datePart T$timePart';
                    backupDate = DateTime.parse(timestampStr);
                  } else {
                    backupDate = stat.modified;
                  }
                } else {
                  backupDate = stat.modified;
                }
              } catch (_) {
                backupDate = stat.modified;
              }
              
              scannedBackups.add(BackupRecord(
                id: path, // Use path as ID for scanned backups
                backupPath: path,
                backupDate: backupDate,
                fileSize: stat.size,
                backupType: 'scanned',
              ));
            }
          } catch (_) {
            // Skip files that can't be read
            continue;
          }
        }
      }
      
      // Merge database backups with scanned backups, sorted by date (newest first)
      final allBackups = [...dbBackups, ...scannedBackups];
      allBackups.sort((a, b) => b.backupDate.compareTo(a.backupDate));
      
      return UseCaseResult.success(allBackups);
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
      String? path;
      bool isScannedBackup = false;
      
      if (filePath != null) {
        path = filePath;
      } else {
        // Check if backupId is a file path (scanned backup)
        final file = File(backupId!);
        if (await file.exists()) {
          path = backupId;
          isScannedBackup = true;
        } else {
          // Look up in database
          final record = await backupRepository.fetchById(backupId);
          if (record == null) {
            return UseCaseResult.failure(
              'Backup not found. The file may have been moved or deleted.',
            );
          }
          path = record.backupPath;
          isScannedBackup = false;
        }
      }
      
      // For scanned backups, verify file still exists
      if (isScannedBackup || filePath != null) {
        final file = File(path);
        if (!await file.exists()) {
          final backupDir = await backupService.ensureBackupDirectory();
          return UseCaseResult.failure(
            'Backup file not found at: $path\n\n'
            'Backups are stored in: $backupDir',
          );
        }
      }
      
      await backupService.restoreFromFile(path);
      return UseCaseResult.success(null);
    } catch (e) {
      return UseCaseResult.failure(
        'Unable to restore from the selected backup: ${e.toString()}',
      );
    }
  }

}
