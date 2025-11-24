import 'package:venuebook/domain/entities/owner_withdrawal.dart';
import 'package:venuebook/domain/repositories/owner_withdrawal_repository.dart';

class InMemoryOwnerWithdrawalRepository implements OwnerWithdrawalRepository {
  final _withdrawals = <String, OwnerWithdrawal>{};

  Future<void> seed(OwnerWithdrawal withdrawal) async {
    _withdrawals[withdrawal.id] = withdrawal;
  }

  @override
  Future<OwnerWithdrawal> create(OwnerWithdrawal withdrawal) async {
    _withdrawals[withdrawal.id] = withdrawal;
    return withdrawal;
  }

  @override
  Future<OwnerWithdrawal?> findById(String id) async {
    return _withdrawals[id];
  }

  @override
  Future<OwnerWithdrawal> update(OwnerWithdrawal withdrawal) async {
    if (!_withdrawals.containsKey(withdrawal.id)) {
      throw StateError('Withdrawal not found');
    }
    _withdrawals[withdrawal.id] = withdrawal;
    return withdrawal;
  }

  @override
  Future<void> delete(String id) async {
    _withdrawals.remove(id);
  }

  @override
  Future<List<OwnerWithdrawal>> fetchByDateRange({
    required DateTime start,
    required DateTime end,
    String? ownerId,
  }) async {
    return _withdrawals.values
        .where(
          (withdrawal) =>
              !withdrawal.withdrawalDate.isBefore(start) &&
              !withdrawal.withdrawalDate.isAfter(end) &&
              (ownerId == null || withdrawal.accountOwnerId == ownerId),
        )
        .toList()
      ..sort((a, b) => b.withdrawalDate.compareTo(a.withdrawalDate));
  }

  @override
  Future<List<OwnerWithdrawal>> fetchByOwner(
    String ownerId, {
    DateTime? start,
    DateTime? end,
  }) async {
    return _withdrawals.values
        .where(
          (withdrawal) =>
              withdrawal.accountOwnerId == ownerId &&
              (start == null || !withdrawal.withdrawalDate.isBefore(start)) &&
              (end == null || !withdrawal.withdrawalDate.isAfter(end)),
        )
        .toList()
      ..sort((a, b) => b.withdrawalDate.compareTo(a.withdrawalDate));
  }

  @override
  Future<double> sumByDateRange({
    required DateTime start,
    required DateTime end,
    String? ownerId,
  }) async {
    return _withdrawals.values
        .where(
          (withdrawal) =>
              !withdrawal.withdrawalDate.isBefore(start) &&
              !withdrawal.withdrawalDate.isAfter(end) &&
              (ownerId == null || withdrawal.accountOwnerId == ownerId),
        )
        .fold<double>(0, (total, withdrawal) => total + withdrawal.amount);
  }
}
