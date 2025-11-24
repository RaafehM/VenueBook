import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/domain/entities/owner_withdrawal.dart';

void main() {
  group('OwnerWithdrawal', () {
    final now = DateTime.utc(2025, 11, 24);

    OwnerWithdrawal buildWithdrawal({
      double amount = 500,
      String purpose = 'Weekly payout',
      DateTime? date,
    }) {
      return OwnerWithdrawal(
        id: 'wd-1',
        accountOwnerId: 'owner-1',
        amount: amount,
        purpose: purpose,
        withdrawalDate: date ?? now,
        createdAt: now,
        updatedAt: now,
      );
    }

    test('trims owner id and purpose', () {
      final withdrawal = OwnerWithdrawal(
        id: 'wd-1',
        accountOwnerId: '  owner-1  ',
        amount: 100,
        purpose: '  Rent share  ',
        withdrawalDate: now,
        createdAt: now,
        updatedAt: now,
      );
      expect(withdrawal.accountOwnerId, 'owner-1');
      expect(withdrawal.purpose, 'Rent share');
    });

    test('throws when amount is invalid or purpose blank', () {
      expect(() => buildWithdrawal(amount: 0), throwsArgumentError);
      expect(() => buildWithdrawal(amount: double.nan), throwsArgumentError);
      expect(() => buildWithdrawal(purpose: '   '), throwsArgumentError);
    });

    test('throws when purpose exceeds max length', () {
      final longPurpose = 'x' * (OwnerWithdrawal.maxPurposeLength + 1);
      expect(() => buildWithdrawal(purpose: longPurpose), throwsArgumentError);
    });

    test('throws when date is in the future', () {
      final future = DateTime.now().add(const Duration(days: 1));
      expect(() => buildWithdrawal(date: future), throwsArgumentError);
    });

    test('copyWith updates fields', () {
      final withdrawal = buildWithdrawal();
      final updated = withdrawal.copyWith(amount: 750, purpose: 'Updated');

      expect(updated.amount, 750);
      expect(updated.purpose, 'Updated');
      expect(updated.id, withdrawal.id);
    });
  });
}
