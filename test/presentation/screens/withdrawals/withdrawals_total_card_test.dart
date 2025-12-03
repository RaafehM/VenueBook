import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/domain/entities/owner_withdrawal.dart';
import 'package:venuebook/presentation/screens/withdrawals/widgets/withdrawals_total_card.dart';

void main() {
  group('WithdrawalsTotalCard', () {
    testWidgets('displays zero when no withdrawals', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: WithdrawalsTotalCard(withdrawals: []),
          ),
        ),
      );

      expect(find.text('Total Withdrawals'), findsOneWidget);
      expect(find.text('0.00 AED'), findsOneWidget);
    });

    testWidgets('calculates total for single withdrawal', (tester) async {
      final withdrawalDate = DateTime.now();
      final withdrawals = [
        OwnerWithdrawal(
          id: 'withdrawal-1',
          accountOwnerId: 'owner-1',
          amount: 1000,
          purpose: 'Monthly salary',
          withdrawalDate: withdrawalDate,
          createdAt: withdrawalDate,
          updatedAt: withdrawalDate,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WithdrawalsTotalCard(withdrawals: withdrawals),
          ),
        ),
      );

      expect(find.text('Total Withdrawals'), findsOneWidget);
      expect(find.text('1000.00 AED'), findsOneWidget);
    });

    testWidgets('calculates total for multiple withdrawals', (tester) async {
      final withdrawalDate = DateTime.now();
      final withdrawals = [
        OwnerWithdrawal(
          id: 'withdrawal-1',
          accountOwnerId: 'owner-1',
          amount: 1000,
          purpose: 'Monthly salary',
          withdrawalDate: withdrawalDate,
          createdAt: withdrawalDate,
          updatedAt: withdrawalDate,
        ),
        OwnerWithdrawal(
          id: 'withdrawal-2',
          accountOwnerId: 'owner-2',
          amount: 500.50,
          purpose: 'Business expenses',
          withdrawalDate: withdrawalDate,
          createdAt: withdrawalDate,
          updatedAt: withdrawalDate,
        ),
        OwnerWithdrawal(
          id: 'withdrawal-3',
          accountOwnerId: 'owner-1',
          amount: 250.25,
          purpose: 'Other',
          withdrawalDate: withdrawalDate,
          createdAt: withdrawalDate,
          updatedAt: withdrawalDate,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WithdrawalsTotalCard(withdrawals: withdrawals),
          ),
        ),
      );

      expect(find.text('Total Withdrawals'), findsOneWidget);
      expect(find.text('1750.75 AED'), findsOneWidget);
    });

    testWidgets('formats currency correctly', (tester) async {
      final withdrawalDate = DateTime.now();
      final withdrawals = [
        OwnerWithdrawal(
          id: 'withdrawal-1',
          accountOwnerId: 'owner-1',
          amount: 1234.56,
          purpose: 'Test',
          withdrawalDate: withdrawalDate,
          createdAt: withdrawalDate,
          updatedAt: withdrawalDate,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WithdrawalsTotalCard(withdrawals: withdrawals),
          ),
        ),
      );

      expect(find.text('1234.56 AED'), findsOneWidget);
    });
  });
}

