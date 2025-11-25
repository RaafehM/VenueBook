import 'package:venuebook/domain/entities/sales_category.dart';
import 'package:venuebook/domain/repositories/sales_category_repository.dart';

class InMemorySalesCategoryRepository implements SalesCategoryRepository {
  final _categories = <String, SalesCategory>{};

  Future<void> seed(SalesCategory category) async {
    _categories[category.id] = category;
  }

  @override
  Future<SalesCategory> create(SalesCategory category) async {
    _categories[category.id] = category;
    return category;
  }

  @override
  Future<SalesCategory> update(SalesCategory category) async {
    if (!_categories.containsKey(category.id)) {
      throw StateError('Sales category not found');
    }
    _categories[category.id] = category;
    return category;
  }

  @override
  Future<void> archive(String id) async {
    final existing = _categories[id];
    if (existing == null) {
      throw StateError('Sales category not found');
    }
    _categories[id] = existing.copyWith(isActive: false);
  }

  @override
  Future<List<SalesCategory>> getAll({bool includeInactive = false}) async {
    return _categories.values
        .where((category) => includeInactive || category.isActive)
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  @override
  Future<SalesCategory?> findById(String id) async {
    return _categories[id];
  }

  @override
  Future<bool> nameExists(String name, {String? excludingId}) async {
    final trimmed = name.trim().toLowerCase();
    return _categories.values.any(
      (category) =>
          category.name.toLowerCase() == trimmed &&
          category.id != (excludingId ?? ''),
    );
  }
}

