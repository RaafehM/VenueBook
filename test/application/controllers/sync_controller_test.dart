import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/controllers/sync_controller.dart';
import 'package:venuebook/application/services/backup_service.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/domain/repositories/app_settings_repository.dart';
import 'package:venuebook/infrastructure/sync/drive_remote_data_source.dart';
import 'package:venuebook/infrastructure/sync/drive_sync_service.dart';

void main() {
  group('SyncController', () {
    late SyncController controller;
    late _InMemorySettingsRepository settings;
    late _FakeDriveRemoteDataSource remote;
    late DriveSyncService syncService;

    setUp(() {
      settings = _InMemorySettingsRepository();
      remote = _FakeDriveRemoteDataSource();
      final backupService = _FakeBackupService();
      syncService = DriveSyncService(
        backupService: backupService,
        remoteDataSource: remote,
        nowProvider: () => DateTime.utc(2024, 1, 1),
      );
      controller = SyncController(
        syncService: syncService,
        remoteDataSource: remote,
        settingsRepository: settings,
      );
    });

    Future<void> settle() async {
      await Future<void>.delayed(Duration.zero);
    }

    test(
      'enables sync by uploading local data when no remote backup',
      () async {
        await settle();
        final result = await controller.enableSync();
        expect(result.isSuccess, isTrue);
        expect(controller.state.isEnabled, isTrue);
        expect(controller.state.lastSyncedAt, isNotNull);
      },
    );

    test('surfaces conflict when remote backup already exists', () async {
      await settle();
      remote.seedRemote(Uint8List.fromList([1, 2, 3]));
      final result = await controller.enableSync();
      expect(result.isSuccess, isTrue);
      expect(controller.state.pendingConflict, isNotNull);

      final resolve = await controller.resolveConflict(
        DriveSyncDirection.download,
      );
      expect(resolve.isSuccess, isTrue);
      expect(controller.state.pendingConflict, isNull);
    });

    test('disables sync and clears metadata', () async {
      await settle();
      await controller.enableSync();

      final result = await controller.disableSync();
      expect(result.isSuccess, isTrue);
      expect(controller.state.isEnabled, isFalse);
    });
  });
}

class _InMemorySettingsRepository implements AppSettingsRepository {
  final Map<String, String> _values = {};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> upsert(String key, String value) async {
    _values[key] = value;
  }
}

class _FakeBackupService implements BackupService {
  @override
  Future<BackupSummary> createBackup({String backupType = 'manual'}) async {
    final file = await File(
      '${Directory.systemTemp.path}/backup-${DateTime.now().millisecondsSinceEpoch}.json',
    ).create(recursive: true);
    await file.writeAsString('{"test":true}');
    return BackupSummary(
      filePath: file.path,
      fileSize: await file.length(),
      createdAt: DateTime.utc(2024, 1, 1),
      metadata: const {},
    );
  }

  @override
  Future<void> deleteBackupFile(String filePath) async {}

  @override
  Future<void> restoreFromFile(String filePath) async {}
}

class _FakeDriveRemoteDataSource implements DriveRemoteDataSource {
  DriveFileMetadata? _metadata;
  Uint8List? _bytes;

  void seedRemote(Uint8List bytes) {
    _bytes = bytes;
    _metadata = DriveFileMetadata(
      id: 'remote',
      name: 'remote.json',
      modifiedTime: DateTime.utc(2024, 1, 1),
      sizeBytes: bytes.length,
    );
  }

  @override
  Future<Uint8List> downloadFile(String fileId) async {
    return _bytes ?? Uint8List(0);
  }

  @override
  Future<DriveFileMetadata?> fetchLatest() async => _metadata;

  @override
  Future<bool> get isSignedIn async => true;

  @override
  Future<void> signIn() async {}

  @override
  Future<void> signOut() async {
    _metadata = null;
    _bytes = null;
  }

  @override
  Future<DriveFileMetadata> uploadBytes({
    required String fileName,
    required Uint8List bytes,
  }) async {
    seedRemote(bytes);
    return _metadata!;
  }
}
