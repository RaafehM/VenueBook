import 'package:venuebook/domain/entities/account_owner.dart';
import 'package:venuebook/domain/repositories/account_owner_repository.dart';

class InMemoryAccountOwnerRepository implements AccountOwnerRepository {
  final _owners = <String, AccountOwner>{};

  Future<void> seed(AccountOwner owner) async {
    _owners[owner.id] = owner;
  }

  @override
  Future<AccountOwner> create(AccountOwner owner) async {
    _owners[owner.id] = owner;
    return owner;
  }

  @override
  Future<AccountOwner?> findById(String id) async {
    return _owners[id];
  }

  @override
  Future<List<AccountOwner>> fetchOwners({bool includeInactive = false}) async {
    final owners = _owners.values.where(
      (owner) => includeInactive || owner.isActive,
    );
    final list = owners.toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  @override
  Future<AccountOwner> update(AccountOwner owner) async {
    if (!_owners.containsKey(owner.id)) {
      throw StateError('Account owner not found');
    }
    _owners[owner.id] = owner;
    return owner;
  }

  @override
  Future<void> archive(String id) async {
    final owner = _owners[id];
    if (owner != null) {
      _owners[id] = owner.copyWith(isActive: false);
    }
  }

  @override
  Future<bool> nameExists(String name, {String? excludingId}) async {
    final lower = name.toLowerCase();
    return _owners.values.any((owner) {
      if (excludingId != null && owner.id == excludingId) {
        return false;
      }
      return owner.name.toLowerCase() == lower;
    });
  }
}
