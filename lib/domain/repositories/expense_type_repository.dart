import 'package:venuebook/domain/entities/expense_type.dart';

/// Abstraction for managing expense types/categories.
abstract class ExpenseTypeRepository {
  /// Creates a new expense type.
  Future<ExpenseType> create(ExpenseType expenseType);

  /// Updates an existing expense type.
  Future<ExpenseType> update(ExpenseType expenseType);

  /// Archives (soft deletes) an expense type by setting isActive to false.
  Future<void> archive(String id);

  /// Retrieves all expense types, optionally including archived ones.
  Future<List<ExpenseType>> fetchTypes({bool includeInactive = false});

  /// Finds an expense type by its ID.
  Future<ExpenseType?> findById(String id);

  /// Checks if an expense type name already exists.
  /// If [excludingId] is provided, excludes that expense type from the check.
  Future<bool> nameExists(String name, {String? excludingId});
}
