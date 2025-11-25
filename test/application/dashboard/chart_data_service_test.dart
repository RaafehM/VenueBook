import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/dashboard/chart_data_service.dart';
import 'package:venuebook/application/use_cases/dashboard/dashboard_use_cases.dart';
import 'package:venuebook/application/use_cases/expense/expense_use_cases.dart';
import 'package:venuebook/application/use_cases/location/location_use_cases.dart';
import 'package:venuebook/application/use_cases/sale/sale_use_cases.dart';
import 'package:venuebook/application/use_cases/sales_category/sales_category_use_cases.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/entities/expense_type.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';
import 'package:venuebook/domain/entities/sale.dart';
import 'package:venuebook/domain/entities/sales_category.dart';

import '../../support/in_memory_expense_repository.dart';
import '../../support/in_memory_expense_type_repository.dart';
import '../../support/in_memory_location_repository.dart';
import '../../support/in_memory_sale_repository.dart';
import '../../support/in_memory_sales_category_repository.dart';

void main() {
  group('ChartDataService', () {
    late InMemorySaleRepository saleRepository;
    late InMemoryExpenseRepository expenseRepository;
    late InMemoryLocationRepository locationRepository;
    late InMemoryExpenseTypeRepository expenseTypeRepository;
    late InMemorySalesCategoryRepository salesCategoryRepository;
    late ChartDataService service;

    setUp(() {
      saleRepository = InMemorySaleRepository();
      expenseRepository = InMemoryExpenseRepository();
      locationRepository = InMemoryLocationRepository();
      expenseTypeRepository = InMemoryExpenseTypeRepository();
      salesCategoryRepository = InMemorySalesCategoryRepository();

      service = ChartDataService(
        getSalesByDateRangeUseCase: GetSalesByDateRangeUseCase(saleRepository),
        getExpensesByDateRangeUseCase:
            GetExpensesByDateRangeUseCase(expenseRepository),
        getExpenseBreakdownUseCase: GetExpenseBreakdownUseCase(
          expenseRepository,
          expenseTypeRepository,
        ),
        getLocationsUseCase: GetLocationsUseCase(locationRepository),
        getSalesCategoriesUseCase:
            GetSalesCategoriesUseCase(salesCategoryRepository),
      );
    });

    test('fails when start date is after end date', () async {
      final start = DateTime.utc(2025, 1, 2);
      final end = DateTime.utc(2025, 1, 1);

      final result = await service.load(start: start, end: end);

      expect(result.isSuccess, isFalse);
      expect(result.error, contains('Start date must be before'));
    });

    test('aggregates trend, location, and breakdown data', () async {
      final base = DateTime.utc(2025, 1, 1);
      await locationRepository.seed(_location('loc-1', 'Downtown', base));
      await locationRepository.seed(_location('loc-2', 'Beach', base));

      await salesCategoryRepository.seed(
        SalesCategory(
          id: 'cat-food',
          name: 'Food',
          createdAt: base,
          updatedAt: base,
        ),
      );
      await salesCategoryRepository.seed(
        SalesCategory(
          id: 'cat-catering',
          name: 'Catering',
          createdAt: base,
          updatedAt: base,
        ),
      );

      await expenseTypeRepository.seed(
        ExpenseType(
          id: 'rent',
          name: 'Rent',
          createdAt: base,
          updatedAt: base,
        ),
      );
      await expenseTypeRepository.seed(
        ExpenseType(
          id: 'supplies',
          name: 'Supplies',
          createdAt: base,
          updatedAt: base,
        ),
      );

      await saleRepository.seed(
        _sale(
          id: 'sale-1',
          locationId: 'loc-1',
          categoryId: 'cat-food',
          amount: 1000,
          date: base,
        ),
      );
      await saleRepository.seed(
        _sale(
          id: 'sale-2',
          locationId: 'loc-1',
          categoryId: 'cat-catering',
          amount: 250,
          date: base.add(const Duration(days: 1)),
        ),
      );
      await saleRepository.seed(
        _sale(
          id: 'sale-3',
          locationId: 'loc-2',
          categoryId: null,
          amount: 200,
          date: base.add(const Duration(days: 2)),
        ),
      );

      await expenseRepository.seed(
        _expense(
          id: 'expense-1',
          locationId: 'loc-1',
          expenseTypeId: 'rent',
          amount: 300,
          date: base,
        ),
      );
      await expenseRepository.seed(
        _expense(
          id: 'expense-2',
          locationId: 'loc-2',
          expenseTypeId: 'supplies',
          amount: 100,
          date: base.add(const Duration(days: 1)),
        ),
      );

      final result = await service.load(
        start: base,
        end: base.add(const Duration(days: 2)),
      );

      expect(result.isSuccess, isTrue);
      final data = result.data!;

      expect(data.totalSales, closeTo(1450, 0.001));
      expect(data.totalExpenses, closeTo(400, 0.001));
      expect(data.salesExpenseTrend, hasLength(3));
      expect(data.salesExpenseTrend.first.totalSales, 1000);
      expect(data.salesExpenseTrend.last.totalExpenses, 0);

      expect(data.locationProfits, hasLength(2));
      expect(data.locationProfits.first.locationName, 'Downtown');
      expect(data.locationProfits.first.netProfit, closeTo(950, 0.001));

      expect(data.expenseBreakdown, hasLength(2));
      expect(data.expenseBreakdown.first.label, 'Rent');

      final salesSlices = data.salesBreakdown;
      expect(salesSlices, hasLength(3));
      expect(
        salesSlices.map((slice) => slice.label),
        containsAll(<String>['Food', 'Catering', 'Uncategorized']),
      );
    });
  });
}

Location _location(String id, String name, DateTime timestamp) {
  return Location(
    id: id,
    name: name,
    description: null,
    createdAt: timestamp,
    updatedAt: timestamp,
    ownershipShares: [
      OwnershipShare(
        id: '$id-owner',
        locationId: id,
        ownerName: 'Owner $id',
        sharePercentage: 100,
        createdAt: timestamp,
        updatedAt: timestamp,
      ),
    ],
  );
}

Sale _sale({
  required String id,
  required String locationId,
  required String? categoryId,
  required double amount,
  required DateTime date,
}) {
  return Sale(
    id: id,
    locationId: locationId,
    amount: amount,
    categoryId: categoryId,
    notes: 'Note $id',
    transactionDate: date,
    createdAt: date,
    updatedAt: date,
  );
}

Expense _expense({
  required String id,
  required String locationId,
  required String expenseTypeId,
  required double amount,
  required DateTime date,
}) {
  return Expense(
    id: id,
    locationId: locationId,
    expenseTypeId: expenseTypeId,
    amount: amount,
    description: 'Desc $id',
    transactionDate: date,
    createdAt: date,
    updatedAt: date,
  );
}

