import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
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

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    tempDir = Directory.systemTemp.createTempSync('venuebook_db_test_');
    PathProviderPlatform.instance = _FakePathProvider(tempDir.path);
  });

  tearDownAll(() {
    tempDir.deleteSync(recursive: true);
  });

  setUp(() async {
    await AppDatabase.instance.resetForTesting();
  });

  tearDown(() async {
    await AppDatabase.instance.resetForTesting();
  });

  test('creates all required tables and indexes', () async {
    final db = await AppDatabase.instance.database;

    expect(await _tableExists(db, 'locations'), isTrue);
    expect(await _tableExists(db, 'ownership_shares'), isTrue);
    expect(await _tableExists(db, 'sales_categories'), isTrue);
    expect(await _tableExists(db, 'sales'), isTrue);
    expect(await _tableExists(db, 'expense_types'), isTrue);
    expect(await _tableExists(db, 'expenses'), isTrue);
    expect(await _tableExists(db, 'account_owners'), isTrue);
    expect(await _tableExists(db, 'owner_withdrawals'), isTrue);
    expect(await _tableExists(db, 'missed_day_notifications'), isTrue);
    expect(await _tableExists(db, 'app_settings'), isTrue);
    expect(await _tableExists(db, 'backups'), isTrue);
    expect(await _tableExists(db, 'attachments'), isTrue);

    expect(await _indexExists(db, 'idx_ownership_shares_location'), isTrue);
    expect(await _indexExists(db, 'idx_sales_location_date'), isTrue);
    expect(await _indexExists(db, 'idx_sales_date'), isTrue);
    expect(await _indexExists(db, 'idx_expenses_location_date'), isTrue);
    expect(await _indexExists(db, 'idx_expenses_date'), isTrue);
    expect(await _indexExists(db, 'idx_expenses_type'), isTrue);
    expect(await _indexExists(db, 'idx_account_owners_name'), isTrue);
    expect(await _indexExists(db, 'idx_owner_withdrawals_date'), isTrue);
    expect(await _indexExists(db, 'idx_owner_withdrawals_owner'), isTrue);
    expect(await _indexExists(db, 'idx_owner_withdrawals_owner_date'), isTrue);
    expect(await _indexExists(db, 'idx_attachments_reference'), isTrue);
    expect(await _indexExists(db, 'idx_attachments_reference_id'), isTrue);
  });

  test('upgrades version 3 database with missing tables', () async {
    // Ensure AppDatabase is closed and reset before creating legacy database
    await AppDatabase.instance.resetForTesting();
    
    final dbPath = p.join(tempDir.path, 'venuebook.db');
    final factory = databaseFactory;

    // Create version 3 database manually
    final legacyDb = await factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 3,
        onCreate: (db, version) async {
          await _createLegacySchema(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          // Should not be called for initial creation
        },
      ),
    );
    // Verify version is set correctly
    final version = await legacyDb.getVersion();
    expect(version, equals(3));
    await legacyDb.close();

    // Now open with AppDatabase which should upgrade from version 3 to 9
    final upgradedDb = await AppDatabase.instance.database;
    final upgradedVersion = await upgradedDb.getVersion();
    expect(upgradedVersion, equals(10));

    expect(await _tableExists(upgradedDb, 'missed_day_notifications'), isTrue);
    expect(await _tableExists(upgradedDb, 'app_settings'), isTrue);
    expect(await _tableExists(upgradedDb, 'backups'), isTrue);
    expect(await _tableExists(upgradedDb, 'attachments'), isTrue);
    expect(await _indexExists(upgradedDb, 'idx_attachments_reference'), isTrue);
    expect(
      await _indexExists(upgradedDb, 'idx_ownership_shares_location'),
      isTrue,
    );
    expect(
      await _indexExists(upgradedDb, 'idx_owner_withdrawals_owner_date'),
      isTrue,
    );
    expect(
      await _indexExists(upgradedDb, 'idx_attachments_reference_id'),
      isTrue,
    );
    expect(
      await _indexExists(upgradedDb, 'idx_sales_category'),
      isTrue,
    );
  });

  test('creates ownership_shares table with account_owner_id NOT NULL', () async {
    final db = await AppDatabase.instance.database;

    // Verify the table structure - account_owner_id should be NOT NULL
    final tableInfo = await db.rawQuery(
      "PRAGMA table_info(ownership_shares);",
    );
    
    final accountOwnerIdColumn = tableInfo.firstWhere(
      (col) => col['name'] == 'account_owner_id',
    );
    expect(accountOwnerIdColumn['notnull'], equals(1), 
      reason: 'account_owner_id should be NOT NULL in new databases');
  });
}

Future<bool> _tableExists(Database db, String table) async {
  final result = await db.rawQuery(
    'SELECT name FROM sqlite_master WHERE type = ? AND name = ?',
    ['table', table],
  );
  return result.isNotEmpty;
}

Future<bool> _indexExists(Database db, String index) async {
  final result = await db.rawQuery(
    'SELECT name FROM sqlite_master WHERE type = ? AND name = ?',
    ['index', index],
  );
  return result.isNotEmpty;
}

Future<void> _createLegacySchema(Database db) async {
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
      is_active INTEGER NOT NULL DEFAULT 1,
      FOREIGN KEY (location_id) REFERENCES locations(id) ON DELETE CASCADE,
      FOREIGN KEY (account_owner_id) REFERENCES account_owners(id),
      CHECK (share_percentage >= 0 AND share_percentage <= 100)
    );
  ''');

  await db.execute('''
    CREATE TABLE sales_categories (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL UNIQUE,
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
      updated_at TEXT NOT NULL,
      FOREIGN KEY (location_id) REFERENCES locations(id),
      FOREIGN KEY (category_id) REFERENCES sales_categories(id),
      CHECK (amount >= 0)
    );
  ''');
  await db.execute(
    'CREATE INDEX idx_sales_location_date '
    'ON sales(location_id, transaction_date);',
  );
  await db.execute(
    'CREATE INDEX idx_sales_date '
    'ON sales(transaction_date);',
  );

  await db.execute('''
    CREATE TABLE expense_types (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL UNIQUE,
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
      updated_at TEXT NOT NULL,
      FOREIGN KEY (location_id) REFERENCES locations(id),
      FOREIGN KEY (expense_type_id) REFERENCES expense_types(id),
      CHECK (amount >= 0)
    );
  ''');
  await db.execute(
    'CREATE INDEX idx_expenses_location_date '
    'ON expenses(location_id, transaction_date);',
  );
  await db.execute(
    'CREATE INDEX idx_expenses_date '
    'ON expenses(transaction_date);',
  );
  await db.execute(
    'CREATE INDEX idx_expenses_type '
    'ON expenses(expense_type_id);',
  );

  // account_owners table already created at the beginning of this function
  await db.execute(
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_account_owners_name '
    'ON account_owners(lower(name));',
  );

  await db.execute('''
    CREATE TABLE owner_withdrawals (
      id TEXT PRIMARY KEY,
      account_owner_id TEXT NOT NULL,
      amount REAL NOT NULL,
      purpose TEXT NOT NULL,
      withdrawal_date TEXT NOT NULL,
      deduct_by_shares INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (account_owner_id) REFERENCES account_owners(id)
          ON DELETE CASCADE,
      CHECK (amount >= 0)
    );
  ''');
  await db.execute(
    'CREATE INDEX idx_owner_withdrawals_date '
    'ON owner_withdrawals(withdrawal_date);',
  );
  await db.execute(
    'CREATE INDEX idx_owner_withdrawals_owner '
    'ON owner_withdrawals(account_owner_id);',
  );
}
