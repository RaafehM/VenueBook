import 'package:venuebook/domain/entities/owner_withdrawal.dart';

/// Contract for persisting and querying owner withdrawals.
abstract class OwnerWithdrawalRepository {
  Future<OwnerWithdrawal> create(OwnerWithdrawal withdrawal);

  Future<OwnerWithdrawal> update(OwnerWithdrawal withdrawal);

  Future<void> delete(String id);

  Future<OwnerWithdrawal?> findById(String id);

  Future<List<OwnerWithdrawal>> fetchByDateRange({
    required DateTime start,
    required DateTime end,
    String? ownerId,
  });

  Future<List<OwnerWithdrawal>> fetchByOwner(
    String ownerId, {
    DateTime? start,
    DateTime? end,
  });

  Future<double> sumByDateRange({
    required DateTime start,
    required DateTime end,
    String? ownerId,
  });
}
