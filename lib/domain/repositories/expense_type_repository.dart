import 'package:venuebook/domain/entities/expense_type.dart';

/// Abstraction for retrieving available expense types/categories.
abstract class ExpenseTypeRepository {
  Future<List<ExpenseType>> fetchTypes({bool includeInactive = false});

  Future<ExpenseType?> findById(String id);
}
