import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/app/venue_book_app.dart';
import 'package:venuebook/application/providers/account_owner_providers.dart';
import 'package:venuebook/application/providers/expense_providers.dart';
import 'package:venuebook/application/providers/location_providers.dart';
import 'package:venuebook/application/providers/sale_providers.dart';
import 'package:venuebook/domain/entities/expense_type.dart';

import 'support/in_memory_expense_repository.dart';
import 'support/in_memory_expense_type_repository.dart';
import 'support/in_memory_account_owner_repository.dart';
import 'support/in_memory_location_repository.dart';
import 'support/in_memory_owner_withdrawal_repository.dart';
import 'support/in_memory_sale_repository.dart';

void main() {
  testWidgets('renders location management shell with empty state', (
    tester,
  ) async {
    final repository = InMemoryLocationRepository();
    final saleRepository = InMemorySaleRepository();
    final expenseRepository = InMemoryExpenseRepository();
    final accountOwnerRepository = InMemoryAccountOwnerRepository();
    final ownerWithdrawalRepository = InMemoryOwnerWithdrawalRepository();
    final now = DateTime.utc(2025, 11, 24);
    final expenseTypeRepository = InMemoryExpenseTypeRepository([
      ExpenseType(id: 'salary', name: 'Salary', createdAt: now, updatedAt: now),
    ]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          locationRepositoryProvider.overrideWithValue(repository),
          saleRepositoryProvider.overrideWithValue(saleRepository),
          expenseRepositoryProvider.overrideWithValue(expenseRepository),
          expenseTypeRepositoryProvider.overrideWithValue(
            expenseTypeRepository,
          ),
          accountOwnerRepositoryProvider.overrideWithValue(
            accountOwnerRepository,
          ),
          ownerWithdrawalRepositoryProvider.overrideWithValue(
            ownerWithdrawalRepository,
          ),
        ],
        child: const VenueBookApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byType(AppBar), findsOneWidget);
    expect(find.text('Location Management'), findsOneWidget);
    expect(find.text('No locations yet'), findsOneWidget);
  });
}
