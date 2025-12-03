import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/domain/entities/owner_withdrawal.dart';
import 'package:venuebook/presentation/screens/withdrawals/widgets/withdrawals_history_view.dart';

void main() {
  group('WithdrawalsHistoryView', () {
    testWidgets('shows empty state when no withdrawals', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: WithdrawalsHistoryView(
              withdrawals: [],
              isLoading: false,
              onEdit: _noop,
              onDelete: _noop,
            ),
          ),
        ),
      );

      expect(find.text('No withdrawals recorded'), findsOneWidget);
      expect(
        find.text('Record your first withdrawal to see it listed here.'),
        findsOneWidget,
      );
    });

    testWidgets('shows loading indicator when loading and empty', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: WithdrawalsHistoryView(
              withdrawals: [],
              isLoading: true,
              onEdit: _noop,
              onDelete: _noop,
            ),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('renders withdrawals in collapsed state', (tester) async {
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
          amount: 500,
          purpose: 'Business expenses',
          withdrawalDate: withdrawalDate,
          createdAt: withdrawalDate,
          updatedAt: withdrawalDate,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WithdrawalsHistoryView(
              withdrawals: withdrawals,
              isLoading: false,
              ownerNameResolver: (id) => id == 'owner-1' ? 'John Doe' : 'Jane Smith',
              onEdit: _noop,
              onDelete: _noop,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Should show owner names and amounts
      expect(find.text('John Doe'), findsOneWidget);
      expect(find.text('Jane Smith'), findsOneWidget);
      expect(find.textContaining('1000'), findsOneWidget);
      expect(find.textContaining('500'), findsOneWidget);

      // Purpose should not be visible when collapsed
      expect(find.text('Monthly salary'), findsNothing);
      expect(find.text('Business expenses'), findsNothing);
    });

    testWidgets('expands to show purpose when tapped', (tester) async {
      final withdrawalDate = DateTime.now();
      final withdrawal = OwnerWithdrawal(
        id: 'withdrawal-1',
        accountOwnerId: 'owner-1',
        amount: 1000,
        purpose: 'Monthly salary payment',
        withdrawalDate: withdrawalDate,
        createdAt: withdrawalDate,
        updatedAt: withdrawalDate,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WithdrawalsHistoryView(
              withdrawals: [withdrawal],
              isLoading: false,
              ownerNameResolver: (id) => 'John Doe',
              onEdit: _noop,
              onDelete: _noop,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Initially collapsed
      expect(find.text('Monthly salary payment'), findsNothing);
      expect(find.text('Purpose'), findsNothing);

      // Tap the card to expand
      final card = find.byType(Card).first;
      await tester.tap(card);
      await tester.pumpAndSettle();

      // Now should show purpose
      expect(find.text('Purpose'), findsOneWidget);
      expect(find.text('Monthly salary payment'), findsOneWidget);
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
    });

    testWidgets('collapses when tapped again', (tester) async {
      final withdrawalDate = DateTime.now();
      final withdrawal = OwnerWithdrawal(
        id: 'withdrawal-1',
        accountOwnerId: 'owner-1',
        amount: 1000,
        purpose: 'Monthly salary payment',
        withdrawalDate: withdrawalDate,
        createdAt: withdrawalDate,
        updatedAt: withdrawalDate,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WithdrawalsHistoryView(
              withdrawals: [withdrawal],
              isLoading: false,
              ownerNameResolver: (id) => 'John Doe',
              onEdit: _noop,
              onDelete: _noop,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Expand
      final card = find.byType(Card).first;
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(find.text('Purpose'), findsOneWidget);

      // Collapse
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(find.text('Purpose'), findsNothing);
    });

    testWidgets('calls onEdit when edit button is tapped', (tester) async {
      final withdrawalDate = DateTime.now();
      final withdrawal = OwnerWithdrawal(
        id: 'withdrawal-1',
        accountOwnerId: 'owner-1',
        amount: 1000,
        purpose: 'Monthly salary',
        withdrawalDate: withdrawalDate,
        createdAt: withdrawalDate,
        updatedAt: withdrawalDate,
      );

      OwnerWithdrawal? editedWithdrawal;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WithdrawalsHistoryView(
              withdrawals: [withdrawal],
              isLoading: false,
              ownerNameResolver: (id) => 'John Doe',
              onEdit: (w) => editedWithdrawal = w,
              onDelete: _noop,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Find and tap edit button (in collapsed state)
      final editButton = find.byIcon(Icons.edit_outlined);
      expect(editButton, findsOneWidget);
      await tester.tap(editButton);
      await tester.pumpAndSettle();

      expect(editedWithdrawal, equals(withdrawal));
    });

    testWidgets('calls onDelete when delete button is tapped', (tester) async {
      final withdrawalDate = DateTime.now();
      final withdrawal = OwnerWithdrawal(
        id: 'withdrawal-1',
        accountOwnerId: 'owner-1',
        amount: 1000,
        purpose: 'Monthly salary',
        withdrawalDate: withdrawalDate,
        createdAt: withdrawalDate,
        updatedAt: withdrawalDate,
      );

      OwnerWithdrawal? deletedWithdrawal;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WithdrawalsHistoryView(
              withdrawals: [withdrawal],
              isLoading: false,
              ownerNameResolver: (id) => 'John Doe',
              onEdit: _noop,
              onDelete: (w) => deletedWithdrawal = w,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Find and tap delete button
      final deleteButton = find.byIcon(Icons.delete_outline);
      expect(deleteButton, findsOneWidget);
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();

      expect(deletedWithdrawal, equals(withdrawal));
    });

    testWidgets('shows edit and delete buttons in expanded state', (tester) async {
      final withdrawalDate = DateTime.now();
      final withdrawal = OwnerWithdrawal(
        id: 'withdrawal-1',
        accountOwnerId: 'owner-1',
        amount: 1000,
        purpose: 'Monthly salary',
        withdrawalDate: withdrawalDate,
        createdAt: withdrawalDate,
        updatedAt: withdrawalDate,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WithdrawalsHistoryView(
              withdrawals: [withdrawal],
              isLoading: false,
              ownerNameResolver: (id) => 'John Doe',
              onEdit: _noop,
              onDelete: _noop,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Expand the card
      final card = find.byType(Card).first;
      await tester.tap(card);
      await tester.pumpAndSettle();

      // Should show Edit and Delete text buttons
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
    });
  });
}

void _noop(OwnerWithdrawal withdrawal) {}

