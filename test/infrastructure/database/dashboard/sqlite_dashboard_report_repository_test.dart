import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:venuebook/infrastructure/database/app_database.dart';
import 'package:venuebook/infrastructure/database/dashboard/sqlite_dashboard_report_repository.dart';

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
  late SqliteDashboardReportRepository repository;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    tempDir = Directory.systemTemp.createTempSync('dashboard_report_repo_');
    PathProviderPlatform.instance = _FakePathProvider(tempDir.path);
  });

  tearDownAll(() {
    tempDir.deleteSync(recursive: true);
  });

  setUp(() async {
    await AppDatabase.instance.resetForTesting();
    database = await AppDatabase.instance.database;
    repository = SqliteDashboardReportRepository(database);
    await _seedBaseData(database);
  });

  tearDown(() async {
    await AppDatabase.instance.resetForTesting();
  });

  group('SqliteDashboardReportRepository', () {
    test('aggregates sales/expenses trend with zero-filled days', () async {
      await _insertSale(
        database,
        id: 'sale-1',
        locationId: 'loc-1',
        amount: 150,
        date: DateTime.utc(2025, 11, 20),
      );
      await _insertExpense(
        database,
        id: 'expense-1',
        locationId: 'loc-1',
        amount: 25,
        date: DateTime.utc(2025, 11, 20),
      );
      await _insertSale(
        database,
        id: 'sale-2',
        locationId: 'loc-1',
        amount: 200,
        date: DateTime.utc(2025, 11, 22),
      );

      final trend = await repository.fetchSalesExpenseTrend(
        start: DateTime.utc(2025, 11, 20),
        end: DateTime.utc(2025, 11, 22),
      );

      expect(trend, hasLength(3));
      expect(trend[0].totalSales, 150);
      expect(trend[0].totalExpenses, 25);
      expect(trend[1].totalSales, 0);
      expect(trend[1].totalExpenses, 0);
      expect(trend[2].totalSales, 200);
      expect(trend[2].totalExpenses, 0);
    });

    test('returns location profit summaries ordered by net profit', () async {
      await _insertSale(
        database,
        id: 'sale-a',
        locationId: 'loc-1',
        amount: 500,
        date: DateTime.utc(2025, 10, 10),
      );
      await _insertExpense(
        database,
        id: 'expense-a',
        locationId: 'loc-1',
        amount: 100,
        date: DateTime.utc(2025, 10, 10),
      );
      await _insertSale(
        database,
        id: 'sale-b',
        locationId: 'loc-2',
        amount: 300,
        date: DateTime.utc(2025, 10, 11),
      );
      await _insertExpense(
        database,
        id: 'expense-b',
        locationId: 'loc-2',
        amount: 250,
        date: DateTime.utc(2025, 10, 11),
      );

      final entries = await repository.fetchLocationProfits(
        start: DateTime.utc(2025, 10, 1),
        end: DateTime.utc(2025, 10, 31),
      );

      expect(entries, hasLength(2));
      expect(entries.first.locationId, 'loc-1');
      expect(entries.first.netProfit, 400);
      expect(entries.last.locationId, 'loc-2');
      expect(entries.last.netProfit, 50);
    });

    test(
      'aggregates sales category breakdown with uncategorized label',
      () async {
        await _insertSale(
          database,
          id: 'sale-cat-1',
          locationId: 'loc-1',
          amount: 120,
          date: DateTime.utc(2025, 9, 15),
          categoryId: 'cat-1',
        );
        await _insertSale(
          database,
          id: 'sale-cat-2',
          locationId: 'loc-1',
          amount: 80,
          date: DateTime.utc(2025, 9, 15),
          categoryId: null,
        );

        final slices = await repository.fetchSalesCategoryBreakdown(
          start: DateTime.utc(2025, 9, 1),
          end: DateTime.utc(2025, 9, 30),
        );

        expect(slices, hasLength(2));
        expect(slices.first.id, 'cat-1');
        expect(slices.first.amount, 120);
        expect(slices.last.id, 'uncategorized');
        expect(slices.last.label, 'Uncategorized');
        expect(slices.last.amount, 80);
      },
    );
  });
}

Future<void> _seedBaseData(Database db) async {
  final now = DateTime.now().toUtc().toIso8601String();
  
  // Create account owner first
  await db.insert('account_owners', {
    'id': 'owner-a',
    'name': 'Owner A',
    'created_at': now,
    'updated_at': now,
    'is_active': 1,
  });
  
  await db.insert('locations', {
    'id': 'loc-1',
    'name': 'Main',
    'description': null,
    'created_at': now,
    'updated_at': now,
    'is_active': 1,
  });
  await db.insert('locations', {
    'id': 'loc-2',
    'name': 'Annex',
    'description': null,
    'created_at': now,
    'updated_at': now,
    'is_active': 1,
  });
  await db.insert('ownership_shares', {
    'id': 'share-1',
    'location_id': 'loc-1',
    'owner_name': 'Owner A',
    'account_owner_id': 'owner-a',
    'share_percentage': 100,
    'created_at': now,
    'updated_at': now,
    'is_active': 1,
  });
  await db.insert('ownership_shares', {
    'id': 'share-2',
    'location_id': 'loc-2',
    'owner_name': 'Owner A',
    'account_owner_id': 'owner-a',
    'share_percentage': 100,
    'created_at': now,
    'updated_at': now,
    'is_active': 1,
  });
  await db.insert('sales_categories', {
    'id': 'cat-1',
    'name': 'Food',
    'description': null,
    'created_at': now,
    'updated_at': now,
    'is_active': 1,
  });
  await db.insert('expense_types', {
    'id': 'utilities',
    'name': 'Utilities',
    'created_at': now,
    'updated_at': now,
    'is_active': 1,
  });
}

Future<void> _insertSale(
  Database db, {
  required String id,
  required String locationId,
  required double amount,
  required DateTime date,
  String? categoryId,
}) async {
  final utcDate = date.toUtc().toIso8601String();
  final now = DateTime.now().toUtc().toIso8601String();
  await db.insert('sales', {
    'id': id,
    'location_id': locationId,
    'amount': amount,
    'category_id': categoryId,
    'notes': null,
    'transaction_date': utcDate,
    'created_at': now,
    'updated_at': now,
  });
}

Future<void> _insertExpense(
  Database db, {
  required String id,
  required String locationId,
  required double amount,
  required DateTime date,
}) async {
  final utcDate = date.toUtc().toIso8601String();
  final now = DateTime.now().toUtc().toIso8601String();
  await db.insert('expenses', {
    'id': id,
    'location_id': locationId,
    'expense_type_id': 'utilities',
    'amount': amount,
    'description': 'Test expense',
    'transaction_date': utcDate,
    'created_at': now,
    'updated_at': now,
  });
}
