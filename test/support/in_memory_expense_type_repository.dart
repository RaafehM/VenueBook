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
}
