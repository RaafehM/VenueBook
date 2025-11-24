import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:venuebook/domain/entities/sale.dart';
import 'package:venuebook/infrastructure/database/sqlite_sale_repository.dart';

void main() {
  sqfliteFfiInit();

  late Database database;
  late SqliteSaleRepository repository;
  final now = DateTime.utc(2025, 11, 24);

  setUp(() async {
    database = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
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
        },
      ),
    );

    repository = SqliteSaleRepository(database);
    await _seedLocation(database, id: 'loc-1', name: 'Downtown');
    await _seedLocation(database, id: 'loc-2', name: 'Mall');
  });

  tearDown(() async {
    await database.close();
  });

  Sale buildSale({
    String id = 'sale-1',
    String locationId = 'loc-1',
    double amount = 1200,
    String? notes = 'Daily sales',
    DateTime? transactionDate,
    DateTime? createdAt,
  }) {
    final timestamp = createdAt ?? now;
    return Sale(
      id: id,
      locationId: locationId,
      amount: amount,
      notes: notes,
      transactionDate: transactionDate ?? now,
      createdAt: timestamp,
      updatedAt: timestamp,
    );
  }

  group('SqliteSaleRepository', () {
    test('create and findById round trip', () async {
      final sale = buildSale();
      await repository.create(sale);

      final stored = await repository.findById(sale.id);
      expect(stored, isNotNull);
      expect(stored!.amount, sale.amount);
      expect(stored.locationId, sale.locationId);
    });

    test('update persists changes', () async {
      final sale = buildSale();
      await repository.create(sale);

      final updated = sale.copyWith(amount: 1500, notes: 'Updated');
      await repository.update(updated);

      final stored = await repository.findById(sale.id);
      expect(stored!.amount, 1500);
      expect(stored.notes, 'Updated');
    });

    test('delete removes sale', () async {
      final sale = buildSale();
      await repository.create(sale);

      await repository.delete(sale.id);
      expect(await repository.findById(sale.id), isNull);
    });

    test('fetchByDateRange filters by location and category', () async {
      await repository.create(buildSale(id: 'sale-1'));
      await repository.create(
        buildSale(
          id: 'sale-2',
          locationId: 'loc-2',
          transactionDate: now.subtract(const Duration(days: 1)),
        ),
      );

      final results = await repository.fetchByDateRange(
        start: now.subtract(const Duration(days: 2)),
        end: now,
        locationId: 'loc-2',
      );

      expect(results.length, 1);
      expect(results.first.id, 'sale-2');
    });

    test('fetchByLocation supports optional date filters', () async {
      await repository.create(buildSale(id: 'sale-1'));
      await repository.create(
        buildSale(
          id: 'sale-2',
          transactionDate: now.subtract(const Duration(days: 10)),
        ),
      );

      final recent = await repository.fetchByLocation(
        'loc-1',
        start: now.subtract(const Duration(days: 5)),
      );

      expect(recent.length, 1);
      expect(recent.first.id, 'sale-1');
    });

    test('fetchRecent orders by transaction date desc', () async {
      await repository.create(
        buildSale(
          id: 'sale-1',
          transactionDate: now.subtract(const Duration(days: 1)),
        ),
      );
      await repository.create(buildSale(id: 'sale-2', transactionDate: now));

      final recent = await repository.fetchRecent(limit: 1);
      expect(recent.single.id, 'sale-2');
    });

    test('sumByDateRange totals amount', () async {
      await repository.create(buildSale(amount: 100));
      await repository.create(
        buildSale(
          id: 'sale-2',
          amount: 200,
          transactionDate: now.subtract(const Duration(days: 3)),
        ),
      );

      final total = await repository.sumByDateRange(
        start: now.subtract(const Duration(days: 5)),
        end: now,
      );
      expect(total, closeTo(300, 0.00001));
    });
  });
}

Future<void> _seedLocation(
  Database database, {
  required String id,
  required String name,
}) async {
  final now = DateTime.utc(2025, 11, 24).toIso8601String();
  await database.insert('locations', {
    'id': id,
    'name': name,
    'description': '',
    'created_at': now,
    'updated_at': now,
    'is_active': 1,
  });
}
