import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/domain/entities/expense_type.dart';

void main() {
  group('ExpenseType', () {
    final now = DateTime.utc(2025, 11, 24);

    ExpenseType buildType({String id = 'salary', String name = 'Salary'}) {
      return ExpenseType(id: id, name: name, createdAt: now, updatedAt: now);
    }

    test('trims and validates name', () {
      final type = buildType(name: '  Utilities  ');
      expect(type.name, 'Utilities');
      expect(() => buildType(name: ''), throwsArgumentError);
    });

    test('enforces max name length', () {
      final longName = 'x' * (ExpenseType.maxNameLength + 1);
      expect(() => buildType(name: longName), throwsArgumentError);
    });

    test('copyWith updates fields', () {
      final type = buildType();
      final updated = type.copyWith(name: 'Rent', isActive: false);
      expect(updated.name, 'Rent');
      expect(updated.isActive, isFalse);
      expect(updated.id, type.id);
    });
  });
}
