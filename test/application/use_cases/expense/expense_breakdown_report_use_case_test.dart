import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/use_cases/expense/expense_breakdown_report_use_case.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/entities/expense_type.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';

import '../../../support/in_memory_expense_repository.dart';
import '../../../support/in_memory_expense_type_repository.dart';
import '../../../support/in_memory_location_repository.dart';

void main() {
  group('GetExpenseBreakdownReportUseCase', () {
    late InMemoryExpenseRepository expenseRepository;
    late InMemoryExpenseTypeRepository expenseTypeRepository;
    late InMemoryLocationRepository locationRepository;
    late GetExpenseBreakdownReportUseCase useCase;

    final rangeStart = DateTime.utc(2025, 1, 1);
    final rangeEnd = DateTime.utc(2025, 1, 31, 23, 59, 59);

    setUp(() async {
      expenseRepository = InMemoryExpenseRepository();
      expenseTypeRepository = InMemoryExpenseTypeRepository();
      locationRepository = InMemoryLocationRepository();
      useCase = GetExpenseBreakdownReportUseCase(
        expenseRepository,
        expenseTypeRepository,
        locationRepository,
      );

      await locationRepository.seed(_location(id: 'loc-1', name: 'Downtown'));
      await locationRepository.seed(_location(id: 'loc-2', name: 'Airport'));
      await expenseTypeRepository.seed(
        _expenseType(id: 'salary', name: 'Salary'),
      );
      await expenseTypeRepository.seed(_expenseType(id: 'rent', name: 'Rent'));

      await expenseRepository.seed(
        _expense(
          id: 'exp-1',
          typeId: 'salary',
          locationId: 'loc-1',
          amount: 500,
          transactionDate: DateTime.utc(2025, 1, 5),
        ),
      );
      await expenseRepository.seed(
        _expense(
          id: 'exp-2',
          typeId: 'salary',
          locationId: 'loc-2',
          amount: 300,
          transactionDate: DateTime.utc(2025, 1, 6),
        ),
      );
      await expenseRepository.seed(
        _expense(
          id: 'exp-3',
          typeId: 'rent',
          locationId: 'loc-1',
          amount: 200,
          transactionDate: DateTime.utc(2025, 1, 10),
        ),
      );
    });

    test('aggregates amounts and percentages per type', () async {
      final result = await useCase.execute(start: rangeStart, end: rangeEnd);

      expect(result.isSuccess, true);
      final report = result.data!;
      expect(report.totalAmount, closeTo(1000, 0.001));
      expect(report.groups, hasLength(2));

      final salaryGroup = report.groups.firstWhere(
        (group) => group.expenseTypeId == 'salary',
      );
      expect(salaryGroup.amount, closeTo(800, 0.001));
      expect(salaryGroup.percentageOfTotal, closeTo(80, 0.01));

      final rentGroup = report.groups.firstWhere(
        (group) => group.expenseTypeId == 'rent',
      );
      expect(rentGroup.amount, closeTo(200, 0.001));
      expect(rentGroup.percentageOfTotal, closeTo(20, 0.01));
    });

    test('provides location level breakdown for each type', () async {
      final result = await useCase.execute(start: rangeStart, end: rangeEnd);

      expect(result.isSuccess, true);
      final report = result.data!;
      final salaryGroup = report.groups.firstWhere(
        (group) => group.expenseTypeId == 'salary',
      );
      expect(salaryGroup.locationShares, hasLength(2));

      final downtown = salaryGroup.locationShares.firstWhere(
        (share) => share.locationId == 'loc-1',
      );
      expect(downtown.amount, closeTo(500, 0.001));
      expect(downtown.percentageOfGroup, closeTo(62.5, 0.1));

      final airport = salaryGroup.locationShares.firstWhere(
        (share) => share.locationId == 'loc-2',
      );
      expect(airport.amount, closeTo(300, 0.001));
      expect(airport.percentageOfGroup, closeTo(37.5, 0.1));
    });

    test('respects optional filters', () async {
      final locationFilter = await useCase.execute(
        start: rangeStart,
        end: rangeEnd,
        locationId: 'loc-1',
      );
      expect(locationFilter.isSuccess, true);
      final locationReport = locationFilter.data!;
      expect(locationReport.totalAmount, closeTo(700, 0.001));
      expect(locationReport.groups, hasLength(2));

      final typeFilter = await useCase.execute(
        start: rangeStart,
        end: rangeEnd,
        expenseTypeId: 'rent',
      );
      expect(typeFilter.isSuccess, true);
      final typeReport = typeFilter.data!;
      expect(typeReport.totalAmount, closeTo(200, 0.001));
      expect(typeReport.groups.single.expenseTypeId, 'rent');
    });

    test('fails when start date is after end date', () async {
      final result = await useCase.execute(start: rangeEnd, end: rangeStart);
      expect(result.isSuccess, false);
      expect(result.error, isNotNull);
    });
  });
}

Expense _expense({
  required String id,
  required String typeId,
  required String locationId,
  required double amount,
  required DateTime transactionDate,
}) {
  final now = DateTime.utc(2025, 1, 1);
  return Expense(
    id: id,
    locationId: locationId,
    expenseTypeId: typeId,
    amount: amount,
    description: 'Test expense',
    transactionDate: transactionDate,
    createdAt: now,
    updatedAt: now,
  );
}

ExpenseType _expenseType({required String id, required String name}) {
  final now = DateTime.utc(2025, 1, 1);
  return ExpenseType(id: id, name: name, createdAt: now, updatedAt: now);
}

Location _location({required String id, required String name}) {
  final now = DateTime.utc(2025, 1, 1);
  return Location(
    id: id,
    name: name,
    description: '',
    createdAt: now,
    updatedAt: now,
    ownershipShares: [
      OwnershipShare(
        id: '$id-share',
        locationId: id,
        ownerName: 'Owner',
        sharePercentage: 100,
        createdAt: now,
        updatedAt: now,
        accountOwnerId: 'owner-1',
      ),
    ],
  );
}
