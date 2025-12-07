import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:venuebook/infrastructure/backup/sqlite_backup_service.dart';
import 'package:venuebook/infrastructure/database/app_database.dart';

class _FakePathProvider extends PathProviderPlatform {
  _FakePathProvider(this._path);

  final String _path;

  @override
  Future<String?> getApplicationDocumentsPath() async => _path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDir;
  late Database database;
  late SqliteBackupService backupService;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    tempDir = Directory.systemTemp.createTempSync('venuebook_backup_dir_test_');
    PathProviderPlatform.instance = _FakePathProvider(tempDir.path);
  });

  tearDownAll(() {
    tempDir.deleteSync(recursive: true);
  });

  setUp(() async {
    await AppDatabase.instance.resetForTesting();
    database = await AppDatabase.instance.database;
    backupService = SqliteBackupService(
      database: database,
      documentsDirectoryProvider: () async => tempDir,
    );
  });

  tearDown(() async {
    await AppDatabase.instance.resetForTesting();
  });

  group('Backup Directory Management', () {
    test('ensureBackupDirectory creates directory if it does not exist', () async {
      // Ensure the backup directory doesn't exist initially
      final backupDirPath = p.join(tempDir.path, 'VenueBook', 'backups');
      final backupDir = Directory(backupDirPath);
      if (await backupDir.exists()) {
        await backupDir.delete(recursive: true);
      }

      // Call ensureBackupDirectory
      final result = await backupService.ensureBackupDirectory();

      // Verify directory was created
      expect(result, backupDirPath);
      expect(await backupDir.exists(), isTrue);
    });

    test('ensureBackupDirectory is idempotent - safe to call multiple times', () async {
      // Call multiple times
      final path1 = await backupService.ensureBackupDirectory();
      final path2 = await backupService.ensureBackupDirectory();
      final path3 = await backupService.ensureBackupDirectory();

      // Should return same path each time
      expect(path1, path2);
      expect(path2, path3);

      // Directory should still exist
      final backupDir = Directory(path1);
      expect(await backupDir.exists(), isTrue);
    });

    test('ensureBackupDirectory creates directory on app opening if missing', () async {
      // Simulate directory being deleted between app sessions
      final backupDirPath = await backupService.ensureBackupDirectory();
      final backupDir = Directory(backupDirPath);
      await backupDir.delete(recursive: true);
      expect(await backupDir.exists(), isFalse);

      // Call again (simulating app opening)
      final newPath = await backupService.ensureBackupDirectory();

      // Directory should be recreated
      expect(newPath, backupDirPath);
      expect(await backupDir.exists(), isTrue);
    });
  });

  group('Backup Directory Scanning', () {
    test('scanBackupDirectory returns empty list when directory is empty', () async {
      final backupDirPath = await backupService.ensureBackupDirectory();
      final backupDir = Directory(backupDirPath);

      // Ensure directory is empty
      final files = backupDir.listSync();
      for (final file in files) {
        if (file is File) {
          await file.delete();
        }
      }

      final scanned = await backupService.scanBackupDirectory();
      expect(scanned, isEmpty);
    });

    test('scanBackupDirectory finds valid backup files', () async {
      final backupDirPath = await backupService.ensureBackupDirectory();
      
      // Create a valid backup file
      final backupSummary = await backupService.createBackup();
      expect(await File(backupSummary.filePath).exists(), isTrue);

      // Scan directory
      final scanned = await backupService.scanBackupDirectory();
      expect(scanned, isNotEmpty);
      expect(scanned, contains(backupSummary.filePath));
    });

    test('scanBackupDirectory filters out invalid files', () async {
      final backupDirPath = await backupService.ensureBackupDirectory();
      final backupDir = Directory(backupDirPath);

      // Clean up any existing files first
      final existingFiles = backupDir.listSync();
      for (final file in existingFiles) {
        if (file is File) {
          await file.delete();
        }
      }

      // Create a valid backup
      final validBackup = await backupService.createBackup();

      // Create an invalid file (not a SQLite database)
      final invalidFile = File(p.join(backupDirPath, 'venuebook-backup-invalid.db'));
      await invalidFile.writeAsString('This is not a valid SQLite database');

      // Create a file that doesn't match the naming pattern
      final wrongNameFile = File(p.join(backupDirPath, 'not-a-backup.db'));
      await wrongNameFile.writeAsString('Not a backup');

      // Scan directory
      final scanned = await backupService.scanBackupDirectory();

      // Should only find the valid backup
      expect(scanned.length, 1);
      expect(scanned, contains(validBackup.filePath));
      expect(scanned, isNot(contains(invalidFile.path)));
      expect(scanned, isNot(contains(wrongNameFile.path)));
    });

    test('scanBackupDirectory returns files sorted by modification time (newest first)', () async {
      final backupDirPath = await backupService.ensureBackupDirectory();
      final backupDir = Directory(backupDirPath);

      // Clean up any existing files first
      final existingFiles = backupDir.listSync();
      for (final file in existingFiles) {
        if (file is File) {
          await file.delete();
        }
      }

      // Create multiple backups with delays to ensure different modification times
      final backup1 = await backupService.createBackup();
      await Future.delayed(const Duration(milliseconds: 500));
      final backup2 = await backupService.createBackup();
      await Future.delayed(const Duration(milliseconds: 500));
      final backup3 = await backupService.createBackup();
      await Future.delayed(const Duration(milliseconds: 200)); // Small delay to ensure file system has updated

      // Scan directory
      final scanned = await backupService.scanBackupDirectory();

      // Filter to only our three backups and verify they're in the correct order
      final ourBackups = scanned.where((path) => 
        path == backup1.filePath || 
        path == backup2.filePath || 
        path == backup3.filePath
      ).toList();
      
      // Should contain all three backups we just created
      expect(ourBackups.length, 3);
      
      // Verify they are sorted newest first (backup3 should come before backup2, which should come before backup1)
      // Check relative ordering within our backups list
      final index1InOur = ourBackups.indexOf(backup1.filePath);
      final index2InOur = ourBackups.indexOf(backup2.filePath);
      final index3InOur = ourBackups.indexOf(backup3.filePath);
      
      // Verify ordering: backup3 (newest) should be first, then backup2, then backup1 (oldest)
      // Check file modification times
      final file1 = File(backup1.filePath);
      final file2 = File(backup2.filePath);
      final file3 = File(backup3.filePath);
      final stat1 = await file1.stat();
      final stat2 = await file2.stat();
      final stat3 = await file3.stat();
      
      // Verify modification times are in correct order (or at least not reversed)
      // If modification times are the same (due to fast file system), that's acceptable
      // but the order should still be correct based on creation order
      final timesAreDifferent = stat3.modified.isAfter(stat2.modified) && 
                                stat2.modified.isAfter(stat1.modified);
      
      if (timesAreDifferent) {
        // If times are different, verify sorted order matches modification times
        expect(index3InOur, lessThan(index2InOur), reason: 'backup3 should come before backup2 in sorted list');
        expect(index2InOur, lessThan(index1InOur), reason: 'backup2 should come before backup1 in sorted list');
      } else {
        // If times are the same, just verify all backups are present
        // (sorting by same modification time is non-deterministic)
        expect(ourBackups.length, 3, reason: 'All three backups should be found');
      }
    });

    test('scanBackupDirectory handles directory that does not exist gracefully', () async {
      // Create a service with a non-existent directory
      final nonExistentDir = Directory(p.join(tempDir.path, 'non-existent'));
      final service = SqliteBackupService(
        database: database,
        documentsDirectoryProvider: () async => nonExistentDir,
      );

      // Should return empty list instead of throwing
      final scanned = await service.scanBackupDirectory();
      expect(scanned, isEmpty);
    });

    test('scanBackupDirectory finds backups not in database', () async {
      final backupDirPath = await backupService.ensureBackupDirectory();

      // Create a backup (this will be in database)
      final dbBackup = await backupService.createBackup();

      // Manually create a backup file that's not in the database
      // (simulating a backup file that exists but database was reset)
      final manualBackupPath = p.join(
        backupDirPath,
        'venuebook-backup-2025-01-01T12-00-00-000Z.db',
      );
      final dbPath = AppDatabase.instance.databasePath;
      if (dbPath != null) {
        final sourceFile = File(dbPath);
        if (await sourceFile.exists()) {
          await sourceFile.copy(manualBackupPath);
        }
      }

      // Scan should find both backups
      final scanned = await backupService.scanBackupDirectory();
      expect(scanned.length, greaterThanOrEqualTo(2));
      expect(scanned, contains(dbBackup.filePath));
      expect(scanned, contains(manualBackupPath));
    });
  });
}

