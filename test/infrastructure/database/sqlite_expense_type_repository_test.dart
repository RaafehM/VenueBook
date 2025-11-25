import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:venuebook/domain/entities/expense_type.dart';
import 'package:venuebook/infrastructure/database/sqlite_expense_type_repository.dart';

void main() {
  sqfliteFfiInit();

  late Database database;
  late SqliteExpenseTypeRepository repository;
  final now = DateTime.utc(2025, 11, 24).toIso8601String();

  setUp(() async {
    database = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE expense_types (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL UNIQUE,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL,
              is_active INTEGER NOT NULL DEFAULT 1
            );
          ''');
        },
      ),
    );
    repository = SqliteExpenseTypeRepository(database);
    await database.insert('expense_types', {
      'id': 'salary',
      'name': 'Salary',
      'created_at': now,
      'updated_at': now,
      'is_active': 1,
    });
    await database.insert('expense_types', {
      'id': 'archived',
      'name': 'Archived',
      'created_at': now,
      'updated_at': now,
      'is_active': 0,
    });
  });

  tearDown(() async {
    await database.close();
  });

  test('create and fetch type', () async {
    final created = await repository.create(
      ExpenseType(
        id: 'new',
        name: 'New Type',
        createdAt: DateTime.parse(now),
        updatedAt: DateTime.parse(now),
      ),
    );
    expect(created.name, 'New Type');

    final fetched = await repository.findById('new');
    expect(fetched, isNotNull);
  });

  test('update persists changes', () async {
    var type = await repository.findById('salary');
    final updatedType = type!.copyWith(
      name: 'Monthly Salary',
      isActive: false,
      updatedAt: DateTime.utc(2025, 11, 25),
    );
    await repository.update(updatedType);

    type = await repository.findById('salary');
    expect(type!.name, 'Monthly Salary');
    expect(type.isActive, isFalse);
  });

  test('archive marks inactive', () async {
    await repository.archive('salary');
    final type = await repository.findById('salary');
    expect(type!.isActive, isFalse);
  });

  test('fetchTypes returns only active by default', () async {
    final types = await repository.fetchTypes();
    expect(types.length, 1);
    expect(types.single.name, 'Salary');
  });

  test('fetchTypes includeInactive returns archived values', () async {
    final types = await repository.fetchTypes(includeInactive: true);
    expect(types.length, 2);
  });

  test('nameExists respects excludingId', () async {
    final exists = await repository.nameExists('salary');
    expect(exists, isTrue);

    final excluding = await repository.nameExists(
      'salary',
      excludingId: 'salary',
    );
    expect(excluding, isFalse);
  });

  test('findById returns matching type', () async {
    final type = await repository.findById('salary');
    expect(type, isNotNull);
    expect(type!.name, 'Salary');
  });
}
