import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:venuebook/domain/entities/sales_category.dart';
import 'package:venuebook/infrastructure/database/sqlite_sales_category_repository.dart';

void main() {
  sqfliteFfiInit();

  late Database database;
  late SqliteSalesCategoryRepository repository;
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
            CREATE TABLE sales_categories (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL UNIQUE,
              description TEXT,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL,
              is_active INTEGER NOT NULL DEFAULT 1
            );
          ''');
        },
      ),
    );
    repository = SqliteSalesCategoryRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  SalesCategory buildCategory({
    required String id,
    required String name,
    bool isActive = true,
  }) {
    return SalesCategory(
      id: id,
      name: name,
      description: 'Desc $name',
      createdAt: now,
      updatedAt: now,
      isActive: isActive,
    );
  }

  test('create and fetch category', () async {
    final category = buildCategory(id: 'cat-1', name: 'Food');
    await repository.create(category);

    final all = await repository.getAll();
    expect(all, hasLength(1));
    expect(all.first.name, 'Food');
  });

  test('update category persists changes', () async {
    final category = buildCategory(id: 'cat-1', name: 'Food');
    await repository.create(category);

    final updated = category.copyWith(
      name: 'Beverages',
      description: 'Drinks',
      isActive: false,
      updatedAt: now.add(const Duration(days: 1)),
    );
    await repository.update(updated);

    final fetched = await repository.findById('cat-1');
    expect(fetched!.name, 'Beverages');
    expect(fetched.description, 'Drinks');
    expect(fetched.isActive, isFalse);
  });

  test('archive marks category inactive', () async {
    final category = buildCategory(id: 'cat-1', name: 'Food');
    await repository.create(category);

    await repository.archive('cat-1');

    final all = await repository.getAll(includeInactive: true);
    expect(all.first.isActive, isFalse);
  });

  test('nameExists respects excludingId', () async {
    final food = buildCategory(id: 'cat-1', name: 'Food');
    final drinks = buildCategory(id: 'cat-2', name: 'Drinks');
    await repository.create(food);
    await repository.create(drinks);

    final exists = await repository.nameExists('food');
    expect(exists, isTrue);

    final excluding = await repository.nameExists(
      'food',
      excludingId: 'cat-1',
    );
    expect(excluding, isFalse);
  });
}

