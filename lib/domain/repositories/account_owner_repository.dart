import 'package:venuebook/domain/entities/account_owner.dart';

/// Contract for managing account owners that can initiate withdrawals.
abstract class AccountOwnerRepository {
  Future<List<AccountOwner>> fetchOwners({bool includeInactive = false});

  Future<AccountOwner?> findById(String id);

  Future<AccountOwner> create(AccountOwner owner);

  Future<AccountOwner> update(AccountOwner owner);

  Future<void> archive(String id);

  Future<bool> nameExists(String name, {String? excludingId});
}
