import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as sqflite_ffi;

/// Centralized SQLite initializer that ensures a single database instance and
/// schema creation across desktop and mobile platforms.
class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();
  static const int _dbVersion = 10;

  sqflite.Database? _database;
  String? _databasePath;
  sqflite.DatabaseFactory? _activeFactory;

  /// Gets the database version.
  static int get dbVersion => _dbVersion;

  /// Gets the current database file path.
  ///
  /// Returns null if the database hasn't been opened yet.
  String? get databasePath => _databasePath;

  /// Closes the database connection and clears the cached instance.
  ///
  /// This is useful when the database file needs to be replaced (e.g., during restore).
  /// The database will be automatically reopened on the next access.
  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }

  Future<sqflite.Database> get database async {
    _database ??= await _open();
    return _database!;
  }

  Future<sqflite.Database> _open() async {
    var factory = sqflite.databaseFactory;
    if (!kIsWeb &&
        (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqflite_ffi.sqfliteFfiInit();
      factory = sqflite_ffi.databaseFactoryFfi;
    }

    final directory = await getApplicationDocumentsDirectory();
    final path = p.join(directory.path, 'venuebook.db');
    _databasePath = path;
    _activeFactory = factory;

    return factory.openDatabase(
      path,
      options: sqflite.OpenDatabaseOptions(
        version: _dbVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
          await _createSchema(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          await _upgradeSchema(db, oldVersion, newVersion);
        },
      ),
    );
  }

  Future<void> _createSchema(sqflite.Database db) async {
    await _createLocationSchema(db);
    await _createSalesSchema(db);
    await _createExpenseTypeSchema(db);
    await _createExpensesSchema(db);
    await _createAccountOwnerSchema(db);
    await _createOwnerWithdrawalSchema(db);
    await _createMissedDayNotificationSchema(db);
    await _createAppSettingsSchema(db);
    await _createBackupsSchema(db);
    await _createAttachmentsSchema(db);
  }

  Future<void> _upgradeSchema(
    sqflite.Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2 && newVersion >= 2) {
      await _createExpenseTypeSchema(db);
      await _createExpensesSchema(db);
    }
    if (oldVersion < 3 && newVersion >= 3) {
      await _createAccountOwnerSchema(db);
      await _createOwnerWithdrawalSchema(db);
    }
    if (oldVersion < 4 && newVersion >= 4) {
      await _createMissedDayNotificationSchema(db);
      await _createAppSettingsSchema(db);
      await _createBackupsSchema(db);
      await _createAttachmentsSchema(db);
    }
    if (oldVersion < 5 && newVersion >= 5) {
      await _upgradeSalesCategoriesSchema(db);
    }
    if (oldVersion < 6 && newVersion >= 6) {
      await _recreateAttachmentsSchema(db);
    }
    if (oldVersion < 7 && newVersion >= 7) {
      await _addPerformanceIndexes(db);
    }
    if (oldVersion < 8 && newVersion >= 8) {
      await _addAccountOwnerIdToOwnershipShares(db);
    }
    if (oldVersion < 9 && newVersion >= 9) {
      await _makeAccountOwnerIdRequired(db);
    }
    if (oldVersion < 10 && newVersion >= 10) {
      await _addOptimizationIndexesVersion10(db);
    }
  }

  Future<void> _createLocationSchema(sqflite.Database db) async {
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
        account_owner_id TEXT NOT NULL,
        share_percentage REAL NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (location_id) REFERENCES locations(id) ON DELETE CASCADE,
        FOREIGN KEY (account_owner_id) REFERENCES account_owners(id),
        CHECK (share_percentage >= 0 AND share_percentage <= 100)
      );
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_ownership_shares_location '
      'ON ownership_shares(location_id);',
    );
  }

  Future<void> _createSalesSchema(sqflite.Database db) async {
    await db.execute('''
      CREATE TABLE sales_categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL UNIQUE,
        description TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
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
      'CREATE INDEX IF NOT EXISTS idx_sales_location_date '
      'ON sales(location_id, transaction_date);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_sales_date '
      'ON sales(transaction_date);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_sales_category '
      'ON sales(category_id);',
    );
  }

  Future<void> _createExpenseTypeSchema(sqflite.Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS expense_types (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL UNIQUE,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1
      );
    ''');
    await _seedDefaultExpenseTypes(db);
  }

  Future<void> _createExpensesSchema(sqflite.Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS expenses (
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
      'CREATE INDEX IF NOT EXISTS idx_expenses_location_date '
      'ON expenses(location_id, transaction_date);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_expenses_date '
      'ON expenses(transaction_date);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_expenses_type '
      'ON expenses(expense_type_id);',
    );
  }

  Future<void> _createAccountOwnerSchema(sqflite.Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS account_owners (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1
      );
    ''');
    await db.execute(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_account_owners_name '
      'ON account_owners(lower(name));',
    );
  }

  Future<void> _createOwnerWithdrawalSchema(sqflite.Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS owner_withdrawals (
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
      'CREATE INDEX IF NOT EXISTS idx_owner_withdrawals_date '
      'ON owner_withdrawals(withdrawal_date);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_owner_withdrawals_owner '
      'ON owner_withdrawals(account_owner_id);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_owner_withdrawals_owner_date '
      'ON owner_withdrawals(account_owner_id, withdrawal_date);',
    );
  }

  Future<void> _createMissedDayNotificationSchema(sqflite.Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS missed_day_notifications (
        id TEXT PRIMARY KEY,
        missed_date TEXT NOT NULL UNIQUE,
        missing_sales INTEGER NOT NULL DEFAULT 0,
        missing_expenses INTEGER NOT NULL DEFAULT 0,
        is_dismissed INTEGER NOT NULL DEFAULT 0,
        dismissed_at TEXT,
        created_at TEXT NOT NULL
      );
    ''');
  }

  Future<void> _createAppSettingsSchema(sqflite.Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL,
        updated_at TEXT NOT NULL
      );
    ''');
  }

  Future<void> _createBackupsSchema(sqflite.Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS backups (
        id TEXT PRIMARY KEY,
        backup_path TEXT NOT NULL,
        backup_date TEXT NOT NULL,
        file_size INTEGER,
        backup_type TEXT NOT NULL DEFAULT 'manual'
      );
    ''');
  }

  Future<void> _createAttachmentsSchema(sqflite.Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS attachments (
        id TEXT PRIMARY KEY,
        reference_type TEXT NOT NULL CHECK(reference_type IN ('sale','expense')),
        reference_id TEXT NOT NULL,
        file_path TEXT NOT NULL,
        file_name TEXT NOT NULL,
        file_size INTEGER NOT NULL CHECK(file_size > 0),
        mime_type TEXT,
        created_at TEXT NOT NULL
      );
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_attachments_reference '
      'ON attachments(reference_type, reference_id);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_attachments_reference_id '
      'ON attachments(reference_id);',
    );
  }

  Future<void> _upgradeSalesCategoriesSchema(sqflite.Database db) async {
    // Add description and updated_at columns to sales_categories table
    try {
      await db.execute(
        'ALTER TABLE sales_categories ADD COLUMN description TEXT;',
      );
    } catch (e) {
      // Column might already exist, ignore
    }
    try {
      await db.execute(
        'ALTER TABLE sales_categories ADD COLUMN updated_at TEXT;',
      );
      // Set updated_at to created_at for existing records
      await db.execute(
        'UPDATE sales_categories SET updated_at = created_at WHERE updated_at IS NULL;',
      );
    } catch (e) {
      // Column might already exist, ignore
    }
  }

  Future<void> _seedDefaultExpenseTypes(sqflite.Database db) async {
    const defaults = <MapEntry<String, String>>[
      MapEntry('salary', 'Salary'),
      MapEntry('utility', 'Utility'),
      MapEntry('rent', 'Rent'),
      MapEntry('supplies', 'Supplies'),
      MapEntry('maintenance', 'Maintenance'),
      MapEntry('marketing', 'Marketing'),
      MapEntry('other', 'Other'),
    ];
    final now = DateTime.now().toUtc().toIso8601String();
    final batch = db.batch();
    for (final entry in defaults) {
      batch.insert('expense_types', {
        'id': entry.key,
        'name': entry.value,
        'created_at': now,
        'updated_at': now,
        'is_active': 1,
      }, conflictAlgorithm: sqflite.ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);
  }

  @visibleForTesting
  Future<void> resetForTesting() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
    if (_databasePath != null) {
      final factory = _activeFactory ?? sqflite.databaseFactory;
      await factory.deleteDatabase(_databasePath!);
      _databasePath = null;
      _activeFactory = null;
    }
  }

  Future<void> _recreateAttachmentsSchema(sqflite.Database db) async {
    final existing = await db.rawQuery('''
      SELECT name FROM sqlite_master
      WHERE type = 'table' AND name = 'attachments'
      ''');
    if (existing.isEmpty) {
      await _createAttachmentsSchema(db);
      return;
    }

    await db.execute('''
      CREATE TABLE IF NOT EXISTS attachments_new (
        id TEXT PRIMARY KEY,
        reference_type TEXT NOT NULL CHECK(reference_type IN ('sale','expense')),
        reference_id TEXT NOT NULL,
        file_path TEXT NOT NULL,
        file_name TEXT NOT NULL,
        file_size INTEGER NOT NULL CHECK(file_size > 0),
        mime_type TEXT,
        created_at TEXT NOT NULL
      );
    ''');

    await db.execute('''
      INSERT INTO attachments_new (
        id,
        reference_type,
        reference_id,
        file_path,
        file_name,
        file_size,
        mime_type,
        created_at
      )
      SELECT
        id,
        reference_type,
        reference_id,
        file_path,
        file_name,
        CASE
          WHEN file_size IS NULL OR file_size <= 0 THEN 1
          ELSE file_size
        END,
        mime_type,
        created_at
      FROM attachments;
    ''');

    await db.execute('DROP TABLE attachments;');
    await db.execute('ALTER TABLE attachments_new RENAME TO attachments;');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_attachments_reference '
      'ON attachments(reference_type, reference_id);',
    );
  }

  Future<void> _addPerformanceIndexes(sqflite.Database db) async {
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_ownership_shares_location '
      'ON ownership_shares(location_id);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_owner_withdrawals_owner_date '
      'ON owner_withdrawals(account_owner_id, withdrawal_date);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_attachments_reference_id '
      'ON attachments(reference_id);',
    );
  }

  Future<void> _addAccountOwnerIdToOwnershipShares(
    sqflite.Database db,
  ) async {
    // Add account_owner_id column (nullable for backward compatibility)
    try {
      await db.execute(
        'ALTER TABLE ownership_shares ADD COLUMN account_owner_id TEXT;',
      );
    } catch (e) {
      // Column might already exist, ignore
    }

    // Create index for the new column
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_ownership_shares_account_owner '
      'ON ownership_shares(account_owner_id);',
    );

    // Try to match existing owner_name values to account_owners
    // This migration attempts to link ownership shares to account owners
    // where the names match (case-insensitive)
    await db.execute('''
      UPDATE ownership_shares
      SET account_owner_id = (
        SELECT id
        FROM account_owners
        WHERE lower(account_owners.name) = lower(ownership_shares.owner_name)
          AND account_owners.is_active = 1
        LIMIT 1
      )
      WHERE account_owner_id IS NULL;
    ''');
  }

  Future<void> _makeAccountOwnerIdRequired(
    sqflite.Database db,
  ) async {
    // First, create account owners for any ownership shares that don't have one
    // This handles legacy data where owner_name exists but no matching account_owner
    await db.execute('''
      INSERT INTO account_owners (id, name, created_at, updated_at, is_active)
      SELECT 
        'owner-' || lower(hex(randomblob(8))),
        owner_name,
        MIN(created_at),
        MAX(updated_at),
        1
      FROM ownership_shares
      WHERE account_owner_id IS NULL
        AND owner_name IS NOT NULL
        AND owner_name != ''
      GROUP BY owner_name
      ON CONFLICT DO NOTHING;
    ''');

    // Now link those ownership shares to the newly created owners
    await db.execute('''
      UPDATE ownership_shares
      SET account_owner_id = (
        SELECT id
        FROM account_owners
        WHERE lower(account_owners.name) = lower(ownership_shares.owner_name)
          AND account_owners.is_active = 1
        LIMIT 1
      )
      WHERE account_owner_id IS NULL;
    ''');

    // SQLite doesn't support ALTER COLUMN to change nullability
    // So we need to recreate the table with NOT NULL constraint
    // Clean up any partially created table from a previous failed migration
    await db.execute('DROP TABLE IF EXISTS ownership_shares_new;');
    
    await db.execute('''
      CREATE TABLE ownership_shares_new (
        id TEXT PRIMARY KEY,
        location_id TEXT NOT NULL,
        owner_name TEXT NOT NULL,
        account_owner_id TEXT NOT NULL,
        share_percentage REAL NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (location_id) REFERENCES locations(id) ON DELETE CASCADE,
        FOREIGN KEY (account_owner_id) REFERENCES account_owners(id),
        CHECK (share_percentage >= 0 AND share_percentage <= 100)
      );
    ''');

    // Copy data from old table to new table, excluding rows without account_owner_id
    // and rows with invalid share_percentage values (outside 0-100 range)
    // Clamp share_percentage to valid range to handle floating point precision issues
    await db.execute('''
      INSERT INTO ownership_shares_new (
        id, location_id, owner_name, account_owner_id, 
        share_percentage, created_at, updated_at, is_active
      )
      SELECT 
        id, location_id, owner_name, account_owner_id,
        CASE 
          WHEN share_percentage < 0 THEN 0.0
          WHEN share_percentage > 100 THEN 100.0
          ELSE share_percentage
        END as share_percentage,
        created_at, updated_at, is_active
      FROM ownership_shares
      WHERE account_owner_id IS NOT NULL
        AND share_percentage IS NOT NULL;
    ''');

    // Drop old table and rename new one
    await db.execute('DROP TABLE ownership_shares;');
    await db.execute('ALTER TABLE ownership_shares_new RENAME TO ownership_shares;');

    // Recreate indexes
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_ownership_shares_location '
      'ON ownership_shares(location_id);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_ownership_shares_account_owner '
      'ON ownership_shares(account_owner_id);',
    );
  }

  Future<void> _addOptimizationIndexesVersion10(sqflite.Database db) async {
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_sales_category '
      'ON sales(category_id);',
    );
  }
}
