import 'package:uuid/uuid.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';
import 'package:venuebook/domain/repositories/location_repository.dart';

const _shareTolerance = 0.001;

typedef _Clock = DateTime Function();
typedef _IdGenerator = String Function();

/// Shared payload representing a single ownership share provided by the UI.
class OwnershipShareInput {
  OwnershipShareInput({
    this.id,
    required this.ownerName,
    required this.sharePercentage,
    this.isActive = true,
    this.accountOwnerId,
  });

  final String? id;
  final String ownerName;
  final double sharePercentage;
  final bool isActive;
  final String? accountOwnerId;
}

class CreateLocationCommand {
  CreateLocationCommand({
    required this.name,
    this.description,
    required this.ownershipShares,
  });

  final String name;
  final String? description;
  final List<OwnershipShareInput> ownershipShares;
}

class UpdateLocationCommand {
  UpdateLocationCommand({
    required this.id,
    required this.name,
    this.description,
    required this.ownershipShares,
    this.isActive = true,
  });

  final String id;
  final String name;
  final String? description;
  final List<OwnershipShareInput> ownershipShares;
  final bool isActive;
}

class CreateLocationUseCase {
  CreateLocationUseCase(
    this._repository, {
    _Clock? clock,
    _IdGenerator? idGenerator,
  }) : _clock = clock ?? (() => DateTime.now().toUtc()),
       _idGenerator = idGenerator ?? const Uuid().v4;

  final LocationRepository _repository;
  final _Clock _clock;
  final _IdGenerator _idGenerator;

  Future<UseCaseResult<Location>> execute(CreateLocationCommand command) async {
    final validationError = _validateCommon(
      command.name,
      command.description,
      command.ownershipShares,
    );
    if (validationError != null) {
      return UseCaseResult.failure(validationError);
    }

    final trimmedName = command.name.trim();
    final exists = await _repository.nameExists(trimmedName);
    if (exists) {
      return UseCaseResult.failure('A location with that name already exists.');
    }

    final locationId = _idGenerator();
    final now = _clock();
    final ownershipShares = _mapShares(
      locationId,
      command.ownershipShares,
      _idGenerator,
      now,
    );

    final location = Location(
      id: locationId,
      name: trimmedName,
      description: command.description?.trim(),
      createdAt: now,
      updatedAt: now,
      ownershipShares: ownershipShares,
    );

    final stored = await _repository.create(location);
    return UseCaseResult.success(stored);
  }
}

class UpdateLocationUseCase {
  UpdateLocationUseCase(
    this._repository, {
    _Clock? clock,
    _IdGenerator? idGenerator,
  }) : _clock = clock ?? (() => DateTime.now().toUtc()),
       _idGenerator = idGenerator ?? const Uuid().v4;

  final LocationRepository _repository;
  final _Clock _clock;
  final _IdGenerator _idGenerator;

  Future<UseCaseResult<Location>> execute(UpdateLocationCommand command) async {
    final validationError = _validateCommon(
      command.name,
      command.description,
      command.ownershipShares,
    );
    if (validationError != null) {
      return UseCaseResult.failure(validationError);
    }

    final existing = await _repository.findById(command.id);
    if (existing == null) {
      return UseCaseResult.failure('Location ${command.id} was not found.');
    }

    final trimmedName = command.name.trim();
    final nameTaken = await _repository.nameExists(
      trimmedName,
      excludingId: command.id,
    );
    if (nameTaken) {
      return UseCaseResult.failure(
        'A different location already uses that name.',
      );
    }

    final ownershipShares = _mapShares(
      command.id,
      command.ownershipShares,
      _idGenerator,
      _clock(),
    );

    final updated = existing.copyWith(
      name: trimmedName,
      description: command.description?.trim(),
      isActive: command.isActive,
      ownershipShares: ownershipShares,
      updatedAt: _clock(),
    );

    await _repository.update(updated);
    await _repository.replaceOwnershipShares(updated.id, ownershipShares);
    return UseCaseResult.success(updated);
  }
}

class DeleteLocationUseCase {
  DeleteLocationUseCase(this._repository);

  final LocationRepository _repository;

  Future<UseCaseResult<void>> execute(String id) async {
    final existing = await _repository.findById(id);
    if (existing == null) {
      return UseCaseResult.failure('Location $id was not found.');
    }
    await _repository.archive(id);
    return UseCaseResult.success(null);
  }
}

class GetLocationsUseCase {
  GetLocationsUseCase(this._repository);

  final LocationRepository _repository;

  Future<UseCaseResult<List<Location>>> execute({
    bool includeInactive = false,
  }) async {
    final locations = await _repository.fetchLocations(
      includeInactive: includeInactive,
    );
    return UseCaseResult.success(locations);
  }
}

class ValidateOwnershipSharesUseCase {
  UseCaseResult<void> execute(List<OwnershipShareInput> shares) {
    final error = _validateShares(shares);
    if (error != null) {
      return UseCaseResult.failure(error);
    }
    return UseCaseResult.success(null);
  }
}

String? _validateCommon(
  String name,
  String? description,
  List<OwnershipShareInput> ownershipShares,
) {
  final trimmedName = name.trim();
  if (trimmedName.isEmpty) {
    return 'Location name is required.';
  }
  if (trimmedName.length > Location.maxNameLength) {
    return 'Location name cannot exceed ${Location.maxNameLength} characters.';
  }
  final trimmedDescription = description?.trim();
  if (trimmedDescription != null &&
      trimmedDescription.length > Location.maxDescriptionLength) {
    return 'Description cannot exceed ${Location.maxDescriptionLength} characters.';
  }
  return _validateShares(ownershipShares);
}

String? _validateShares(List<OwnershipShareInput> ownershipShares) {
  if (ownershipShares.isEmpty) {
    return 'At least one ownership share is required.';
  }
  var total = 0.0;
  for (final share in ownershipShares) {
    final trimmedOwner = share.ownerName.trim();
    if (trimmedOwner.isEmpty) {
      return 'Owner name is required for each share.';
    }
    if (trimmedOwner.length > OwnershipShare.maxOwnerNameLength) {
      return 'Owner name cannot exceed ${OwnershipShare.maxOwnerNameLength} characters.';
    }
    if (share.accountOwnerId == null || share.accountOwnerId!.trim().isEmpty) {
      return 'Account owner must be selected for each share.';
    }
    if (!share.sharePercentage.isFinite) {
      return 'Share percentages must be finite numbers.';
    }
    if (share.sharePercentage < 0 || share.sharePercentage > 100) {
      return 'Share percentages must fall between 0 and 100.';
    }
    total += share.sharePercentage;
  }
  if ((total - 100).abs() > _shareTolerance) {
    return 'Ownership shares must total 100%. Currently at ${total.toStringAsFixed(2)}%.';
  }
  return null;
}

List<OwnershipShare> _mapShares(
  String locationId,
  List<OwnershipShareInput> inputs, [
  _IdGenerator idGenerator = _defaultIdGenerator,
  DateTime? timestamp,
]) {
  final effectiveTimestamp = (timestamp ?? DateTime.now()).toUtc();
  return inputs
      .map(
        (input) {
          if (input.accountOwnerId == null || input.accountOwnerId!.trim().isEmpty) {
            throw ArgumentError('AccountOwner ID is required for all ownership shares');
          }
          return OwnershipShare(
            id: input.id ?? idGenerator(),
            locationId: locationId,
            ownerName: input.ownerName.trim(),
            sharePercentage: input.sharePercentage,
            createdAt: effectiveTimestamp,
            updatedAt: effectiveTimestamp,
            isActive: input.isActive,
            accountOwnerId: input.accountOwnerId!.trim(),
          );
        },
      )
      .toList(growable: false);
}

String _defaultIdGenerator() => const Uuid().v4();
