import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/domain/entities/sales_category.dart';

void main() {
  group('SalesCategory', () {
    final now = DateTime.utc(2025, 11, 24);

    SalesCategory buildCategory({
      String id = 'cat-1',
      String name = 'Food',
      String? description = 'Primary sales',
      bool isActive = true,
    }) {
      return SalesCategory(
        id: id,
        name: name,
        description: description,
        createdAt: now,
        updatedAt: now,
        isActive: isActive,
      );
    }

    test('trims name and description', () {
      final category = buildCategory(name: '  Food ', description: ' Summary ');
      expect(category.name, 'Food');
      expect(category.description, 'Summary');
    });

    test('throws when name empty', () {
      expect(
        () => buildCategory(name: '   '),
        throwsArgumentError,
      );
    });

    test('throws when name exceeds limit', () {
      final longName = 'F' * (SalesCategory.maxNameLength + 1);
      expect(
        () => buildCategory(name: longName),
        throwsArgumentError,
      );
    });

    test('throws when description exceeds limit', () {
      final longDescription = 'D' * (SalesCategory.maxDescriptionLength + 1);
      expect(
        () => buildCategory(description: longDescription),
        throwsArgumentError,
      );
    });

    test('copyWith updates fields', () {
      final category = buildCategory();
      final updated = category.copyWith(
        name: 'Beverages',
        description: 'Drinks',
        isActive: false,
      );
      expect(updated.name, 'Beverages');
      expect(updated.description, 'Drinks');
      expect(updated.isActive, isFalse);
    });
  });
}

