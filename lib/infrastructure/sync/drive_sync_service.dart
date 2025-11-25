import 'dart:io';
import 'dart:typed_data';

import 'package:venuebook/application/services/backup_service.dart';
import 'package:venuebook/infrastructure/sync/drive_remote_data_source.dart';

enum DriveSyncDirection { upload, download }

class DriveSyncSummary {
  DriveSyncSummary({
    required this.direction,
    required this.syncedAt,
    required this.metadata,
  });

  final DriveSyncDirection direction;
  final DateTime syncedAt;
  final DriveFileMetadata metadata;
}

class DriveSyncService {
  DriveSyncService({
    required this.backupService,
    required this.remoteDataSource,
    DateTime Function()? nowProvider,
  }) : _nowProvider = nowProvider ?? DateTime.now;

  final BackupService backupService;
  final DriveRemoteDataSource remoteDataSource;
  final DateTime Function() _nowProvider;

  Future<DriveFileMetadata?> fetchRemoteMetadata() {
    return remoteDataSource.fetchLatest();
  }

  Future<DriveSyncSummary> uploadLatest() async {
    final backup = await backupService.createBackup(backupType: 'cloud');
    final file = File(backup.filePath);
    final bytes = await file.readAsBytes();
    final metadata = await remoteDataSource.uploadBytes(
      fileName: file.uri.pathSegments.last,
      bytes: Uint8List.fromList(bytes),
    );
    return DriveSyncSummary(
      direction: DriveSyncDirection.upload,
      syncedAt: _nowProvider(),
      metadata: metadata,
    );
  }

  Future<DriveSyncSummary> downloadLatest(DriveFileMetadata metadata) async {
    final bytes = await remoteDataSource.downloadFile(metadata.id);
    final temp = await _writeTemp(bytes);
    try {
      await backupService.restoreFromFile(temp.path);
    } finally {
      if (await temp.exists()) {
        await temp.delete();
      }
    }
    return DriveSyncSummary(
      direction: DriveSyncDirection.download,
      syncedAt: _nowProvider(),
      metadata: metadata,
    );
  }

  Future<File> _writeTemp(Uint8List bytes) async {
    final directory = await Directory.systemTemp.createTemp('venuebook-sync');
    final file = File('${directory.path}/download.json');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }
}
