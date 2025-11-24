import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_common_ffi.dart';

/// Centralized SQLite initializer that ensures a single database instance and
/// schema creation across desktop and mobile platforms.
class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  Database? _database;

  Future<Database> get database async {
    _database ??= await _open();
    return _database!;
  }

  Future<Database> _open() async {
    DatabaseFactory factory = databaseFactory;
    if (!kIsWeb &&
        (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      factory = databaseFactoryFfi;
    }

    final directory = await getApplicationDocumentsDirectory();
    final path = p.join(directory.path, 'venuebook.db');

    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
          await _createSchema(db);
        },
      ),
    );
  }

  Future<void> _createSchema(Database db) async {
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
        share_percentage REAL NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (location_id) REFERENCES locations(id) ON DELETE CASCADE,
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
      'CREATE INDEX IF NOT EXISTS idx_sales_location_date '
      'ON sales(location_id, transaction_date);',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_sales_date '
      'ON sales(transaction_date);',
    );
  }
}
