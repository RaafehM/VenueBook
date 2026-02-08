import 'package:venuebook/domain/entities/expense_type.dart';
import 'package:venuebook/domain/repositories/expense_type_repository.dart';

class InMemoryExpenseTypeRepository implements ExpenseTypeRepository {
  InMemoryExpenseTypeRepository([List<ExpenseType>? initialTypes]) {
    for (final type in initialTypes ?? const []) {
      _types[type.id] = type;
    }
  }

  final _types = <String, ExpenseType>{};

  Future<void> seed(ExpenseType type) async {
    _types[type.id] = type;
  }

  @override
  Future<ExpenseType> create(ExpenseType expenseType) async {
    _types[expenseType.id] = expenseType;
    return expenseType;
  }

  @override
  Future<ExpenseType> update(ExpenseType expenseType) async {
    if (!_types.containsKey(expenseType.id)) {
      throw StateError('Expense type not found');
    }
    _types[expenseType.id] = expenseType;
    return expenseType;
  }

  @override
  Future<void> archive(String id) async {
    final existing = _types[id];
    if (existing == null) {
      throw StateError('Expense type not found');
    }
    _types[id] = existing.copyWith(isActive: false);
  }

  @override
  Future<ExpenseType?> findById(String id) async {
    return _types[id];
  }

  @override
  Future<List<ExpenseType>> fetchTypes({bool includeInactive = false}) async {
    return _types.values
        .where((type) => includeInactive || type.isActive)
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  @override
  Future<bool> nameExists(String name, {String? excludingId}) async {
    final trimmed = name.trim().toLowerCase();
    return _types.values.any(
      (type) =>
          type.name.toLowerCase() == trimmed && type.id != (excludingId ?? ''),
    );
  }
}
