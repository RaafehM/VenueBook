import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/providers/account_owner_providers.dart';
import 'package:venuebook/domain/entities/account_owner.dart';
import 'package:venuebook/domain/entities/owner_withdrawal.dart';
import 'package:venuebook/presentation/screens/account_owners/account_owner_management_screen.dart';

import '../../../support/in_memory_account_owner_repository.dart';
import '../../../support/in_memory_owner_withdrawal_repository.dart';

void main() {
  final now = DateTime.utc(2025, 11, 24);

  group('AccountOwnerManagementScreen', () {
    testWidgets('shows empty state when no owners exist', (tester) async {
      final ownerRepository = InMemoryAccountOwnerRepository();
      final withdrawalRepository = InMemoryOwnerWithdrawalRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            accountOwnerRepositoryProvider.overrideWithValue(ownerRepository),
            ownerWithdrawalRepositoryProvider.overrideWithValue(
              withdrawalRepository,
            ),
          ],
          child: const MaterialApp(home: AccountOwnerManagementScreen()),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('No account owners yet'), findsOneWidget);
    });

    testWidgets('renders owners and withdrawals', (tester) async {
      final ownerRepository = InMemoryAccountOwnerRepository();
      final withdrawalRepository = InMemoryOwnerWithdrawalRepository();

      await ownerRepository.seed(
        AccountOwner(
          id: 'owner-1',
          name: 'Alice',
          createdAt: now,
          updatedAt: now,
        ),
      );
      // Use a date within the last 7 days (default range)
      final withdrawalDate = DateTime.now().subtract(const Duration(days: 1));
      await withdrawalRepository.seed(
        OwnerWithdrawal(
          id: 'wd-1',
          accountOwnerId: 'owner-1',
          amount: 200,
          purpose: 'Weekly payout',
          withdrawalDate: withdrawalDate,
          createdAt: withdrawalDate,
          updatedAt: withdrawalDate,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            accountOwnerRepositoryProvider.overrideWithValue(ownerRepository),
            ownerWithdrawalRepositoryProvider.overrideWithValue(
              withdrawalRepository,
            ),
          ],
          child: const MaterialApp(home: AccountOwnerManagementScreen()),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Alice'), findsWidgets);
      expect(find.text('Weekly payout'), findsWidgets);
    });
  });
}
