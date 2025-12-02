import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:venuebook/infrastructure/backup/json_backup_service.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  group('JsonBackupService', () {
    late Database database;
    late Directory tempDir;
    late JsonBackupService service;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('venuebook-backups');
      database = await databaseFactory.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) async => _createSchema(db),
        ),
      );
      service = JsonBackupService(
        database: database,
        documentsDirectoryProvider: () async => tempDir,
        nowProvider: () => DateTime.utc(2025, 1, 1, 12, 0),
        deviceIdProvider: () => 'test-device',
      );
    });

    tearDown(() async {
      await database.close();
      await tempDir.delete(recursive: true);
    });

    test('creates JSON backup with metadata', () async {
      await _seedSampleData(database);

      final summary = await service.createBackup();

      expect(summary.filePath, contains('venuebook-backup'));
      final file = File(summary.filePath);
      expect(await file.exists(), isTrue);

      final content = jsonDecode(await file.readAsString()) as Map;
      expect(content['metadata']['device_id'], 'test-device');
      expect(content['metadata']['total_records'], greaterThan(0));
      expect(content['data']['locations'], isNotEmpty);
    });

    test('restores data from JSON backup', () async {
      await _seedSampleData(database);
      final summary = await service.createBackup();

      // Wipe data.
      await database.delete('ownership_shares');
      await database.delete('locations');

      await service.restoreFromFile(summary.filePath);

      final locations = await database.query('locations');
      expect(locations, hasLength(1));
    });
  });
}

Future<void> _createSchema(Database db) async {
  await db.execute('''
    CREATE TABLE IF NOT EXISTS account_owners (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      is_active INTEGER NOT NULL DEFAULT 1
    );
  ''');
  await db.execute('''
    CREATE TABLE locations (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      description TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      is_active INTEGER NOT NULL DEFAULT 1
    );
  ''');
  await db.execute('''
    CREATE TABLE ownership_shares (
      id TEXT PRIMARY KEY,
      location_id TEXT NOT NULL,
      owner_name TEXT NOT NULL,
      account_owner_id TEXT,
      share_percentage REAL NOT NULL,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (location_id) REFERENCES locations(id) ON DELETE CASCADE,
      FOREIGN KEY (account_owner_id) REFERENCES account_owners(id)
    );
  ''');
  await db.execute('''
    CREATE TABLE sales_categories (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      created_at TEXT NOT NULL,
      is_active INTEGER NOT NULL DEFAULT 1
    );
  ''');
  await db.execute('''
    CREATE TABLE sales (
      id TEXT PRIMARY KEY,
      location_id TEXT NOT NULL,
      amount REAL NOT NULL,
      category_id TEXT,
      notes TEXT,
      transaction_date TEXT NOT NULL,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    );
  ''');
  await db.execute('''
    CREATE TABLE expense_types (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      is_active INTEGER NOT NULL DEFAULT 1
    );
  ''');
  await db.execute('''
    CREATE TABLE expenses (
      id TEXT PRIMARY KEY,
      location_id TEXT NOT NULL,
      expense_type_id TEXT NOT NULL,
      amount REAL NOT NULL,
      description TEXT NOT NULL,
      transaction_date TEXT NOT NULL,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    );
  ''');
  await db.execute('''
    CREATE TABLE IF NOT EXISTS account_owners (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      is_active INTEGER NOT NULL DEFAULT 1
    );
  ''');
  await db.execute('''
    CREATE TABLE owner_withdrawals (
      id TEXT PRIMARY KEY,
      account_owner_id TEXT NOT NULL,
      amount REAL NOT NULL,
      purpose TEXT NOT NULL,
      withdrawal_date TEXT NOT NULL,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    );
  ''');
  await db.execute('''
    CREATE TABLE missed_day_notifications (
      id TEXT PRIMARY KEY,
      missed_date TEXT NOT NULL UNIQUE,
      missing_sales INTEGER NOT NULL,
      missing_expenses INTEGER NOT NULL,
      created_at TEXT NOT NULL
    );
  ''');
  await db.execute('''
    CREATE TABLE app_settings (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL,
      updated_at TEXT NOT NULL
    );
  ''');
  await db.execute('''
    CREATE TABLE backups (
      id TEXT PRIMARY KEY,
      backup_path TEXT NOT NULL,
      backup_date TEXT NOT NULL,
      file_size INTEGER,
      backup_type TEXT NOT NULL DEFAULT 'manual'
    );
  ''');
  await db.execute('''
    CREATE TABLE attachments (
      id TEXT PRIMARY KEY,
      reference_type TEXT NOT NULL,
      reference_id TEXT NOT NULL,
      file_path TEXT NOT NULL,
      file_name TEXT NOT NULL,
      file_size INTEGER,
      mime_type TEXT,
      created_at TEXT NOT NULL
    );
  ''');
}

Future<void> _seedSampleData(Database db) async {
  final now = DateTime.utc(2025, 1, 1).toIso8601String();
  await db.insert('locations', {
    'id': 'loc-1',
    'name': 'Main Hall',
    'description': 'Test location',
    'created_at': now,
    'updated_at': now,
    'is_active': 1,
  });
  await db.insert('ownership_shares', {
    'id': 'share-1',
    'location_id': 'loc-1',
    'owner_name': 'Owner A',
    'share_percentage': 100,
    'created_at': now,
    'updated_at': now,
  });
  await db.insert('expense_types', {
    'id': 'expense-type',
    'name': 'Rent',
    'created_at': now,
    'updated_at': now,
    'is_active': 1,
  });
  await db.insert('expenses', {
    'id': 'expense-1',
    'location_id': 'loc-1',
    'expense_type_id': 'expense-type',
    'amount': 1000,
    'description': 'Rent',
    'transaction_date': now,
    'created_at': now,
    'updated_at': now,
  });
}
