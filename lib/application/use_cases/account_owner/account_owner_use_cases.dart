import 'package:uuid/uuid.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/domain/entities/account_owner.dart';
import 'package:venuebook/domain/repositories/account_owner_repository.dart';

typedef _Clock = DateTime Function();
typedef _IdGenerator = String Function();

class CreateAccountOwnerCommand {
  CreateAccountOwnerCommand({required this.name});

  final String name;
}

class UpdateAccountOwnerCommand {
  UpdateAccountOwnerCommand({
    required this.id,
    required this.name,
    this.isActive = true,
  });

  final String id;
  final String name;
  final bool isActive;
}

class CreateAccountOwnerUseCase {
  CreateAccountOwnerUseCase(
    this._repository, {
    _IdGenerator? idGenerator,
    _Clock? clock,
  }) : _idGenerator = idGenerator ?? const Uuid().v4,
       _clock = clock ?? (() => DateTime.now().toUtc());

  final AccountOwnerRepository _repository;
  final _IdGenerator _idGenerator;
  final _Clock _clock;

  Future<UseCaseResult<AccountOwner>> execute(
    CreateAccountOwnerCommand command,
  ) async {
    final validation = _validateName(command.name);
    if (validation != null) {
      return UseCaseResult.failure(validation);
    }

    final trimmedName = command.name.trim();
    final exists = await _repository.nameExists(trimmedName);
    if (exists) {
      return UseCaseResult.failure(
        'An account owner with that name already exists.',
      );
    }

    final now = _clock();
    final owner = AccountOwner(
      id: _idGenerator(),
      name: trimmedName,
      createdAt: now,
      updatedAt: now,
    );
    final stored = await _repository.create(owner);
    return UseCaseResult.success(stored);
  }
}

class UpdateAccountOwnerUseCase {
  UpdateAccountOwnerUseCase(this._repository, {_Clock? clock})
    : _clock = clock ?? (() => DateTime.now().toUtc());

  final AccountOwnerRepository _repository;
  final _Clock _clock;

  Future<UseCaseResult<AccountOwner>> execute(
    UpdateAccountOwnerCommand command,
  ) async {
    final validation = _validateName(command.name);
    if (validation != null) {
      return UseCaseResult.failure(validation);
    }

    final existing = await _repository.findById(command.id);
    if (existing == null) {
      return UseCaseResult.failure(
        'Account owner ${command.id} was not found.',
      );
    }

    final trimmedName = command.name.trim();
    final nameTaken = await _repository.nameExists(
      trimmedName,
      excludingId: command.id,
    );
    if (nameTaken) {
      return UseCaseResult.failure(
        'A different account owner already uses that name.',
      );
    }

    final updated = existing.copyWith(
      name: trimmedName,
      isActive: command.isActive,
      updatedAt: _clock(),
    );
    await _repository.update(updated);
    return UseCaseResult.success(updated);
  }
}

class ArchiveAccountOwnerUseCase {
  ArchiveAccountOwnerUseCase(this._repository);

  final AccountOwnerRepository _repository;

  Future<UseCaseResult<void>> execute(String id) async {
    final existing = await _repository.findById(id);
    if (existing == null) {
      return UseCaseResult.failure('Account owner $id was not found.');
    }
    await _repository.archive(id);
    return UseCaseResult.success(null);
  }
}

class GetAccountOwnersUseCase {
  GetAccountOwnersUseCase(this._repository);

  final AccountOwnerRepository _repository;

  Future<UseCaseResult<List<AccountOwner>>> execute({
    bool includeInactive = false,
  }) async {
    final owners = await _repository.fetchOwners(
      includeInactive: includeInactive,
    );
    return UseCaseResult.success(owners);
  }
}

String? _validateName(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) {
    return 'Account owner name is required.';
  }
  if (trimmed.length > AccountOwner.maxNameLength) {
    return 'Name cannot exceed ${AccountOwner.maxNameLength} characters.';
  }
  return null;
}
