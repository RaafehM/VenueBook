import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/use_cases/expense/expense_breakdown_report_use_case.dart';
import 'package:venuebook/application/use_cases/expense/expense_use_cases.dart';
import 'package:venuebook/application/use_cases/expense_type/expense_type_use_cases.dart';
import 'package:venuebook/domain/repositories/expense_repository.dart';
import 'package:venuebook/domain/repositories/expense_type_repository.dart';
import 'package:venuebook/infrastructure/database/sqlite_expense_repository.dart';
import 'package:venuebook/infrastructure/database/sqlite_expense_type_repository.dart';

import 'location_providers.dart';

final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  final database = ref.watch(databaseProvider);
  return SqliteExpenseRepository(database);
});

final expenseTypeRepositoryProvider = Provider<ExpenseTypeRepository>((ref) {
  final database = ref.watch(databaseProvider);
  return SqliteExpenseTypeRepository(database);
});

final expenseValidationProvider = Provider<ExpenseValidationService>((_) {
  return ExpenseValidationService();
});

final createExpenseUseCaseProvider = Provider<CreateExpenseUseCase>((ref) {
  return CreateExpenseUseCase(
    ref.watch(expenseRepositoryProvider),
    ref.watch(expenseValidationProvider),
  );
});

final updateExpenseUseCaseProvider = Provider<UpdateExpenseUseCase>((ref) {
  return UpdateExpenseUseCase(
    ref.watch(expenseRepositoryProvider),
    ref.watch(expenseValidationProvider),
  );
});

final deleteExpenseUseCaseProvider = Provider<DeleteExpenseUseCase>((ref) {
  return DeleteExpenseUseCase(ref.watch(expenseRepositoryProvider));
});

final getExpensesByDateRangeUseCaseProvider =
    Provider<GetExpensesByDateRangeUseCase>((ref) {
      return GetExpensesByDateRangeUseCase(
        ref.watch(expenseRepositoryProvider),
      );
    });

final getExpensesByLocationUseCaseProvider =
    Provider<GetExpensesByLocationUseCase>((ref) {
      return GetExpensesByLocationUseCase(ref.watch(expenseRepositoryProvider));
    });

final getExpensesByTypeUseCaseProvider = Provider<GetExpensesByTypeUseCase>((
  ref,
) {
  return GetExpensesByTypeUseCase(ref.watch(expenseRepositoryProvider));
});

final getExpenseBreakdownReportUseCaseProvider =
    Provider<GetExpenseBreakdownReportUseCase>((ref) {
      return GetExpenseBreakdownReportUseCase(
        ref.watch(expenseRepositoryProvider),
        ref.watch(expenseTypeRepositoryProvider),
        ref.watch(locationRepositoryProvider),
      );
    });

final createExpenseTypeUseCaseProvider = Provider<CreateExpenseTypeUseCase>((
  ref,
) {
  return CreateExpenseTypeUseCase(ref.watch(expenseTypeRepositoryProvider));
});

final updateExpenseTypeUseCaseProvider = Provider<UpdateExpenseTypeUseCase>((
  ref,
) {
  return UpdateExpenseTypeUseCase(ref.watch(expenseTypeRepositoryProvider));
});

final archiveExpenseTypeUseCaseProvider = Provider<ArchiveExpenseTypeUseCase>((
  ref,
) {
  return ArchiveExpenseTypeUseCase(ref.watch(expenseTypeRepositoryProvider));
});

final getExpenseTypesUseCaseProvider = Provider<GetExpenseTypesUseCase>((ref) {
  return GetExpenseTypesUseCase(ref.watch(expenseTypeRepositoryProvider));
});
