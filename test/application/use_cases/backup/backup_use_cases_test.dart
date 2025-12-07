import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/services/backup_service.dart';
import 'package:venuebook/application/use_cases/backup/backup_use_cases.dart';
import 'package:venuebook/domain/entities/backup_record.dart';
import 'package:venuebook/domain/repositories/backup_repository.dart';

void main() {
  group('Backup use cases', () {
    late FakeBackupRepository repository;
    late FakeBackupService service;

    setUp(() {
      repository = FakeBackupRepository();
      service = FakeBackupService();
    });

    test('creates backup and stores metadata', () async {
      final useCase = CreateBackupUseCase(
        backupRepository: repository,
        backupService: service,
        idGenerator: () => 'backup-id',
      );

      final result = await useCase.execute();
      expect(result.isSuccess, true);
      expect(repository.items, hasLength(1));
      expect(repository.items.first.id, 'backup-id');
      expect(repository.items.first.fileSize, 512);
      expect(service.createCalls, 1);
    });

    test('lists backups', () async {
      repository.items = [
        BackupRecord(
          id: 'b1',
          backupPath: '/tmp/b1.json',
          backupDate: DateTime.utc(2025, 1, 1),
          fileSize: 100,
        ),
        BackupRecord(
          id: 'b2',
          backupPath: '/tmp/b2.json',
          backupDate: DateTime.utc(2025, 2, 1),
          fileSize: 200,
        ),
      ];

      final useCase = GetBackupsUseCase(
        backupRepository: repository,
        backupService: service,
      );
      final result = await useCase.execute();
      expect(result.isSuccess, true);
      expect(result.data, hasLength(2));
    });

    test('restores backup by id', () async {
      repository.items = [
        BackupRecord(
          id: 'b1',
          backupPath: '/tmp/b1.json',
          backupDate: DateTime.utc(2025, 1, 1),
          fileSize: 100,
        ),
      ];

      final useCase = RestoreBackupUseCase(
        backupRepository: repository,
        backupService: service,
      );

      final result = await useCase.execute(backupId: 'b1');
      expect(result.isSuccess, true);
      expect(service.restoreCalls, ['/tmp/b1.json']);
    });

    test('returns error when restore id is missing', () async {
      final useCase = RestoreBackupUseCase(
        backupRepository: repository,
        backupService: service,
      );

      final result = await useCase.execute(backupId: 'missing');
      expect(result.isSuccess, false);
      expect(result.error, contains('Backup not found'));
    });

    test('deletes backup and removes file', () async {
      repository.items = [
        BackupRecord(
          id: 'b1',
          backupPath: '/tmp/b1.json',
          backupDate: DateTime.utc(2025, 1, 1),
          fileSize: 100,
        ),
      ];

      final useCase = DeleteBackupUseCase(
        backupRepository: repository,
        backupService: service,
      );

      final result = await useCase.execute('b1');
      expect(result.isSuccess, true);
      expect(repository.items, isEmpty);
      expect(service.deletedPaths, ['/tmp/b1.json']);
    });
  });
}

class FakeBackupRepository implements BackupRepository {
  List<BackupRecord> items = [];

  @override
  Future<BackupRecord> create(BackupRecord record) async {
    items.add(record);
    return record;
  }

  @override
  Future<void> delete(String id) async {
    items.removeWhere((element) => element.id == id);
  }

  @override
  Future<List<BackupRecord>> fetchAll() async => List.unmodifiable(items);

  @override
  Future<BackupRecord?> fetchById(String id) async {
    try {
      return items.firstWhere((element) => element.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<BackupRecord?> fetchLatest() async {
    if (items.isEmpty) {
      return null;
    }
    return items.reduce((a, b) => a.backupDate.isAfter(b.backupDate) ? a : b);
  }
}

class FakeBackupService implements BackupService {
  int createCalls = 0;
  final List<String> restoreCalls = [];
  final List<String> deletedPaths = [];

  @override
  Future<BackupSummary> createBackup({String backupType = 'manual'}) async {
    createCalls += 1;
    return BackupSummary(
      filePath: '/tmp/backup.json',
      fileSize: 512,
      createdAt: DateTime.utc(2025, 1, 1),
      metadata: const {'total_records': 10},
    );
  }

  @override
  Future<void> deleteBackupFile(String filePath) async {
    deletedPaths.add(filePath);
  }

  @override
  Future<void> restoreFromFile(String filePath) async {
    restoreCalls.add(filePath);
  }

  @override
  Future<String> ensureBackupDirectory() async => '/tmp/backups';

  @override
  Future<List<String>> scanBackupDirectory() async => [];
}
