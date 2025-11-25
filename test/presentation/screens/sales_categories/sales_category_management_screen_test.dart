import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/providers/sales_category_providers.dart';
import 'package:venuebook/domain/entities/sales_category.dart';
import 'package:venuebook/presentation/screens/sales_categories/sales_category_management_screen.dart';

import '../../../support/in_memory_sales_category_repository.dart';

void main() {
  group('SalesCategoryManagementScreen', () {
    final now = DateTime.utc(2025, 11, 24);

    SalesCategory buildCategory(String id, String name) {
      return SalesCategory(
        id: id,
        name: name,
        description: '$name description',
        createdAt: now,
        updatedAt: now,
      );
    }

    testWidgets('shows empty state when no categories exist', (tester) async {
      final repository = InMemorySalesCategoryRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            salesCategoryRepositoryProvider.overrideWithValue(repository),
          ],
          child: const MaterialApp(
            home: SalesCategoryManagementScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('No sales categories yet'), findsOneWidget);
      expect(find.text('Add Category'), findsWidgets);
    });

    testWidgets('renders categories list', (tester) async {
      final repository = InMemorySalesCategoryRepository();
      await repository.seed(buildCategory('cat-1', 'Food'));
      await repository.seed(buildCategory('cat-2', 'Beverages'));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            salesCategoryRepositoryProvider.overrideWithValue(repository),
          ],
          child: const MaterialApp(
            home: SalesCategoryManagementScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Food'), findsWidgets);
      expect(find.text('Beverages'), findsWidgets);
      expect(find.text('Add Category'), findsWidgets);
    });
  });
}

