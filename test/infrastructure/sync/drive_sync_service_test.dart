import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/services/backup_service.dart';
import 'package:venuebook/infrastructure/sync/drive_remote_data_source.dart';
import 'package:venuebook/infrastructure/sync/drive_sync_service.dart';

void main() {
  group('DriveSyncService', () {
    late _FakeBackupService backupService;
    late _FakeDriveRemoteDataSource remote;
    late DriveSyncService service;

    setUp(() {
      backupService = _FakeBackupService();
      remote = _FakeDriveRemoteDataSource();
      service = DriveSyncService(
        backupService: backupService,
        remoteDataSource: remote,
        nowProvider: () => DateTime.utc(2024, 1, 1),
      );
    });

    test('uploadLatest pushes latest backup to remote', () async {
      final summary = await service.uploadLatest();

      expect(remote.lastUpload, isNotNull);
      expect(summary.direction, DriveSyncDirection.upload);
      expect(summary.metadata.id, remote.lastUpload!.id);
    });

    test('downloadLatest restores remote backup', () async {
      final metadata = await service.uploadLatest();
      final restored = await service.downloadLatest(metadata.metadata);

      expect(restored.direction, DriveSyncDirection.download);
      expect(backupService.latestRestorePath, isNotNull);
    });
  });
}

class _FakeBackupService implements BackupService {
  String? latestRestorePath;

  @override
  Future<BackupSummary> createBackup({String backupType = 'manual'}) async {
    final file = await _tempFile();
    await file.writeAsString('{"data":"test"}');
    return BackupSummary(
      filePath: file.path,
      fileSize: await file.length(),
      createdAt: DateTime.utc(2024, 1, 1),
      metadata: const {},
    );
  }

  @override
  Future<void> deleteBackupFile(String filePath) async {
    final file = File(filePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  @override
  Future<void> restoreFromFile(String filePath) async {
    latestRestorePath = filePath;
  }

  Future<File> _tempFile() async {
    final directory = await Directory.systemTemp.createTemp('venuebook-test');
    return File('${directory.path}/backup.json');
  }
}

class _FakeDriveRemoteDataSource implements DriveRemoteDataSource {
  DriveFileMetadata? lastUpload;
  Uint8List? storedBytes;

  @override
  Future<Uint8List> downloadFile(String fileId) async {
    if (storedBytes == null) {
      throw StateError('No bytes stored');
    }
    return storedBytes!;
  }

  @override
  Future<DriveFileMetadata?> fetchLatest() async => lastUpload;

  @override
  Future<bool> get isSignedIn async => true;

  @override
  Future<void> signIn() async {}

  @override
  Future<void> signOut() async {}

  @override
  Future<DriveFileMetadata> uploadBytes({
    required String fileName,
    required Uint8List bytes,
  }) async {
    storedBytes = bytes;
    lastUpload = DriveFileMetadata(
      id: 'file-1',
      name: fileName,
      modifiedTime: DateTime.utc(2024, 1, 1),
      sizeBytes: bytes.length,
    );
    return lastUpload!;
  }
}
