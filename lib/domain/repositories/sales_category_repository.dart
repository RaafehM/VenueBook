import 'package:venuebook/domain/entities/sales_category.dart';

/// Abstraction for managing sales categories.
abstract class SalesCategoryRepository {
  /// Creates a new sales category.
  Future<SalesCategory> create(SalesCategory category);

  /// Updates an existing sales category.
  Future<SalesCategory> update(SalesCategory category);

  /// Archives (soft deletes) a sales category by setting isActive to false.
  Future<void> archive(String id);

  /// Retrieves all sales categories, optionally including archived ones.
  Future<List<SalesCategory>> getAll({bool includeInactive = false});

  /// Finds a sales category by its ID.
  Future<SalesCategory?> findById(String id);

  /// Checks if a category name already exists.
  /// If [excludingId] is provided, excludes that category from the check.
  Future<bool> nameExists(String name, {String? excludingId});
}

