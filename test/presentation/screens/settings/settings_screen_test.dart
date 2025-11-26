import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/providers/backup_providers.dart';
import 'package:venuebook/application/providers/app_settings_providers.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/services/backup_service.dart';
import 'package:venuebook/application/use_cases/backup/backup_use_cases.dart';
import 'package:venuebook/application/providers/sync_providers.dart';
import 'package:venuebook/infrastructure/sync/drive_remote_data_source.dart';
import 'package:venuebook/infrastructure/sync/drive_sync_service.dart';
import 'package:venuebook/domain/entities/backup_record.dart';
import 'package:venuebook/domain/repositories/app_settings_repository.dart';
import 'package:venuebook/domain/repositories/backup_repository.dart';
import 'package:venuebook/domain/entities/theme_preference.dart';
import 'package:venuebook/presentation/screens/settings/settings_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('shows backups and triggers actions', (tester) async {
    final binding = tester.binding;
    binding.window.physicalSizeTestValue = const Size(1400, 2000);
    binding.window.devicePixelRatioTestValue = 1.0;
    addTearDown(() {
      binding.window.clearPhysicalSizeTestValue();
      binding.window.clearDevicePixelRatioTestValue();
    });

    final getUseCase = _TestGetBackupsUseCase(sampleRecords);
    final createUseCase = _TestCreateBackupUseCase();
    final deleteUseCase = _TestDeleteBackupUseCase();
    final restoreUseCase = _TestRestoreBackupUseCase();
    final appSettings = _FakeAppSettingsRepository();
    final remote = _FakeDriveRemoteDataSource();
    final syncBackupService = _FakeBackupServiceForSync();
    final driveSyncService = DriveSyncService(
      backupService: syncBackupService,
      remoteDataSource: remote,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          getBackupsUseCaseProvider.overrideWithValue(getUseCase),
          createBackupUseCaseProvider.overrideWithValue(createUseCase),
          deleteBackupUseCaseProvider.overrideWithValue(deleteUseCase),
          restoreBackupUseCaseProvider.overrideWithValue(restoreUseCase),
          appSettingsRepositoryProvider.overrideWithValue(appSettings),
          driveRemoteDataSourceProvider.overrideWithValue(remote),
          driveSyncServiceProvider.overrideWithValue(driveSyncService),
        ],
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Local backups'), findsOneWidget);
    expect(find.textContaining('Last backup:'), findsOneWidget);
    expect(find.text('Missed day notifications'), findsOneWidget);
    expect(find.text('Cloud sync (Google Drive)'), findsOneWidget);
    expect(find.text('System'), findsOneWidget);

    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();

    final storedSettings = await appSettings.read(
      'missed_day_notification_settings',
    );
    expect(storedSettings, contains('"enabled":false'));

    await tester.tap(find.text('Create backup'));
    await tester.pump();
    expect(createUseCase.called, isTrue);

    await tester.tap(find.byTooltip('Restore').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Restore'));
    await tester.pumpAndSettle();
    expect(restoreUseCase.calledWithId, 'b1');

    await tester.tap(find.byTooltip('Delete').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(deleteUseCase.deletedId, 'b1');

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(
      await appSettings.read('app_theme_preference'),
      ThemePreference.dark.storageValue,
    );

    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();
    expect(
      await appSettings.read('app_theme_preference'),
      ThemePreference.system.storageValue,
    );
  });
}

final sampleRecords = [
  BackupRecord(
    id: 'b1',
    backupPath: '/tmp/b1.json',
    backupDate: DateTime.utc(2025, 1, 1, 10),
    fileSize: 1024,
  ),
];

class _StubBackupRepository implements BackupRepository {
  @override
  Future<BackupRecord> create(BackupRecord record) =>
      throw UnimplementedError();

  @override
  Future<void> delete(String id) => throw UnimplementedError();

  @override
  Future<List<BackupRecord>> fetchAll() => throw UnimplementedError();

  @override
  Future<BackupRecord?> fetchById(String id) => throw UnimplementedError();

  @override
  Future<BackupRecord?> fetchLatest() => throw UnimplementedError();
}

class _StubBackupService implements BackupService {
  @override
  Future<BackupSummary> createBackup({String backupType = 'manual'}) =>
      throw UnimplementedError();

  @override
  Future<void> deleteBackupFile(String filePath) => throw UnimplementedError();

  @override
  Future<void> restoreFromFile(String filePath) => throw UnimplementedError();
}

class _TestGetBackupsUseCase extends GetBackupsUseCase {
  _TestGetBackupsUseCase(this.records)
    : super(backupRepository: _StubBackupRepository());

  final List<BackupRecord> records;

  @override
  Future<UseCaseResult<List<BackupRecord>>> execute() async {
    return UseCaseResult.success(records);
  }
}

class _TestCreateBackupUseCase extends CreateBackupUseCase {
  _TestCreateBackupUseCase()
    : super(
        backupRepository: _StubBackupRepository(),
        backupService: _StubBackupService(),
      );

  bool called = false;

  @override
  Future<UseCaseResult<BackupRecord>> execute({
    String backupType = 'manual',
  }) async {
    called = true;
    return UseCaseResult.success(sampleRecords.first);
  }
}

class _TestDeleteBackupUseCase extends DeleteBackupUseCase {
  _TestDeleteBackupUseCase()
    : super(
        backupRepository: _StubBackupRepository(),
        backupService: _StubBackupService(),
      );

  String? deletedId;

  @override
  Future<UseCaseResult<void>> execute(String backupId) async {
    deletedId = backupId;
    return UseCaseResult.success(null);
  }
}

class _TestRestoreBackupUseCase extends RestoreBackupUseCase {
  _TestRestoreBackupUseCase()
    : super(
        backupRepository: _StubBackupRepository(),
        backupService: _StubBackupService(),
      );

  String? calledWithId;

  @override
  Future<UseCaseResult<void>> execute({
    String? backupId,
    String? filePath,
  }) async {
    calledWithId = backupId;
    return UseCaseResult.success(null);
  }
}

class _FakeAppSettingsRepository implements AppSettingsRepository {
  final Map<String, String> _store = {};

  @override
  Future<String?> read(String key) async => _store[key];

  @override
  Future<void> upsert(String key, String value) async {
    _store[key] = value;
  }
}

class _FakeDriveRemoteDataSource implements DriveRemoteDataSource {
  DriveFileMetadata? metadata;
  Uint8List data = Uint8List(0);

  @override
  Future<Uint8List> downloadFile(String fileId) async => data;

  @override
  Future<DriveFileMetadata?> fetchLatest() async => metadata;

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
    data = bytes;
    metadata = DriveFileMetadata(
      id: 'fake',
      name: fileName,
      modifiedTime: DateTime.utc(2024, 1, 1),
      sizeBytes: bytes.length,
    );
    return metadata!;
  }
}

class _FakeBackupServiceForSync implements BackupService {
  @override
  Future<BackupSummary> createBackup({String backupType = 'manual'}) async {
    final file = await File(
      '${Directory.systemTemp.path}/fake-backup-${DateTime.now().millisecondsSinceEpoch}.json',
    ).create(recursive: true);
    await file.writeAsBytes(const [1, 2, 3]);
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
