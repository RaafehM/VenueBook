import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/infrastructure/database/sqlite_expense_repository.dart';

void main() {
  sqfliteFfiInit();

  late Database database;
  late SqliteExpenseRepository repository;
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
        },
      ),
    );

    repository = SqliteExpenseRepository(database);
    await _seedLocation(database, id: 'loc-1', name: 'Downtown');
    await _seedLocation(database, id: 'loc-2', name: 'Mall');
    await _seedExpenseType(database, id: 'salary', name: 'Salary');
    await _seedExpenseType(database, id: 'rent', name: 'Rent');
  });

  tearDown(() async {
    await database.close();
  });

  Expense buildExpense({
    String id = 'expense-1',
    String locationId = 'loc-1',
    String expenseTypeId = 'salary',
    double amount = 500,
    String description = 'Weekly payroll',
    DateTime? transactionDate,
    DateTime? createdAt,
  }) {
    final timestamp = createdAt ?? now;
    return Expense(
      id: id,
      locationId: locationId,
      expenseTypeId: expenseTypeId,
      amount: amount,
      description: description,
      transactionDate: transactionDate ?? now,
      createdAt: timestamp,
      updatedAt: timestamp,
    );
  }

  group('SqliteExpenseRepository', () {
    test('create and findById round trip', () async {
      final expense = buildExpense();
      await repository.create(expense);

      final stored = await repository.findById(expense.id);
      expect(stored, isNotNull);
      expect(stored!.amount, expense.amount);
      expect(stored.description, expense.description);
    });

    test('update persists changes', () async {
      final expense = buildExpense();
      await repository.create(expense);

      final updated = expense.copyWith(amount: 650, description: 'Updated');
      await repository.update(updated);

      final stored = await repository.findById(expense.id);
      expect(stored!.amount, 650);
      expect(stored.description, 'Updated');
    });

    test('delete removes expense', () async {
      final expense = buildExpense();
      await repository.create(expense);

      await repository.delete(expense.id);
      expect(await repository.findById(expense.id), isNull);
    });

    test('fetchByDateRange filters by optional fields', () async {
      await repository.create(buildExpense(id: 'expense-1'));
      await repository.create(
        buildExpense(
          id: 'expense-2',
          locationId: 'loc-2',
          expenseTypeId: 'rent',
          transactionDate: now.subtract(const Duration(days: 1)),
        ),
      );

      final results = await repository.fetchByDateRange(
        start: now.subtract(const Duration(days: 2)),
        end: now,
        locationId: 'loc-2',
        expenseTypeId: 'rent',
      );

      expect(results.length, 1);
      expect(results.first.id, 'expense-2');
    });

    test('fetchByLocation respects optional date filters', () async {
      await repository.create(buildExpense(id: 'expense-1'));
      await repository.create(
        buildExpense(
          id: 'expense-2',
          transactionDate: now.subtract(const Duration(days: 10)),
        ),
      );

      final recent = await repository.fetchByLocation(
        'loc-1',
        start: now.subtract(const Duration(days: 5)),
      );
      expect(recent.length, 1);
      expect(recent.first.id, 'expense-1');
    });

    test('fetchByType filters by expense type', () async {
      await repository.create(
        buildExpense(id: 'expense-1', expenseTypeId: 'salary'),
      );
      await repository.create(
        buildExpense(
          id: 'expense-2',
          expenseTypeId: 'rent',
          transactionDate: now.subtract(const Duration(days: 3)),
        ),
      );

      final rentExpenses = await repository.fetchByType(
        'rent',
        start: now.subtract(const Duration(days: 5)),
      );

      expect(rentExpenses.length, 1);
      expect(rentExpenses.first.id, 'expense-2');
    });

    test('fetchRecent orders by transaction date desc', () async {
      await repository.create(
        buildExpense(
          id: 'expense-1',
          transactionDate: now.subtract(const Duration(days: 1)),
        ),
      );
      await repository.create(
        buildExpense(id: 'expense-2', transactionDate: now),
      );

      final recent = await repository.fetchRecent(limit: 1);
      expect(recent.single.id, 'expense-2');
    });

    test('sumByDateRange totals amount', () async {
      await repository.create(buildExpense(amount: 100));
      await repository.create(
        buildExpense(
          id: 'expense-2',
          amount: 250,
          transactionDate: now.subtract(const Duration(days: 3)),
        ),
      );

      final total = await repository.sumByDateRange(
        start: now.subtract(const Duration(days: 5)),
        end: now,
      );

      expect(total, closeTo(350, 0.00001));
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

Future<void> _seedExpenseType(
  Database database, {
  required String id,
  required String name,
}) async {
  final now = DateTime.utc(2025, 11, 24).toIso8601String();
  await database.insert('expense_types', {
    'id': id,
    'name': name,
    'created_at': now,
    'updated_at': now,
    'is_active': 1,
  });
}
