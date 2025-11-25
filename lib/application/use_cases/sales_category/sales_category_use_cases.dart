import 'package:uuid/uuid.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/domain/entities/sales_category.dart';
import 'package:venuebook/domain/repositories/sales_category_repository.dart';

typedef _Clock = DateTime Function();
typedef _IdGenerator = String Function();

class CreateSalesCategoryCommand {
  CreateSalesCategoryCommand({
    required this.name,
    this.description,
  });

  final String name;
  final String? description;
}

class UpdateSalesCategoryCommand {
  UpdateSalesCategoryCommand({
    required this.id,
    required this.name,
    this.description,
    this.isActive = true,
  });

  final String id;
  final String name;
  final String? description;
  final bool isActive;
}

class CreateSalesCategoryUseCase {
  CreateSalesCategoryUseCase(
    this._repository, {
    _IdGenerator? idGenerator,
    _Clock? clock,
  }) : _idGenerator = idGenerator ?? const Uuid().v4,
       _clock = clock ?? (() => DateTime.now().toUtc());

  final SalesCategoryRepository _repository;
  final _IdGenerator _idGenerator;
  final _Clock _clock;

  Future<UseCaseResult<SalesCategory>> execute(
    CreateSalesCategoryCommand command,
  ) async {
    final validation = _validateName(command.name);
    if (validation != null) {
      return UseCaseResult.failure(validation);
    }

    final validationDesc = _validateDescription(command.description);
    if (validationDesc != null) {
      return UseCaseResult.failure(validationDesc);
    }

    final trimmedName = command.name.trim();
    final exists = await _repository.nameExists(trimmedName);
    if (exists) {
      return UseCaseResult.failure(
        'A sales category with that name already exists.',
      );
    }

    final now = _clock();
    final category = SalesCategory(
      id: _idGenerator(),
      name: trimmedName,
      description: command.description?.trim(),
      createdAt: now,
      updatedAt: now,
    );
    final stored = await _repository.create(category);
    return UseCaseResult.success(stored);
  }
}

class UpdateSalesCategoryUseCase {
  UpdateSalesCategoryUseCase(this._repository, {_Clock? clock})
      : _clock = clock ?? (() => DateTime.now().toUtc());

  final SalesCategoryRepository _repository;
  final _Clock _clock;

  Future<UseCaseResult<SalesCategory>> execute(
    UpdateSalesCategoryCommand command,
  ) async {
    final validation = _validateName(command.name);
    if (validation != null) {
      return UseCaseResult.failure(validation);
    }

    final validationDesc = _validateDescription(command.description);
    if (validationDesc != null) {
      return UseCaseResult.failure(validationDesc);
    }

    final existing = await _repository.findById(command.id);
    if (existing == null) {
      return UseCaseResult.failure(
        'Sales category ${command.id} was not found.',
      );
    }

    final trimmedName = command.name.trim();
    final nameTaken = await _repository.nameExists(
      trimmedName,
      excludingId: command.id,
    );
    if (nameTaken) {
      return UseCaseResult.failure(
        'A different sales category already uses that name.',
      );
    }

    final updated = existing.copyWith(
      name: trimmedName,
      description: command.description?.trim(),
      isActive: command.isActive,
      updatedAt: _clock(),
    );
    await _repository.update(updated);
    return UseCaseResult.success(updated);
  }
}

class ArchiveSalesCategoryUseCase {
  ArchiveSalesCategoryUseCase(this._repository);

  final SalesCategoryRepository _repository;

  Future<UseCaseResult<void>> execute(String id) async {
    final existing = await _repository.findById(id);
    if (existing == null) {
      return UseCaseResult.failure('Sales category $id was not found.');
    }
    await _repository.archive(id);
    return UseCaseResult.success(null);
  }
}

class GetSalesCategoriesUseCase {
  GetSalesCategoriesUseCase(this._repository);

  final SalesCategoryRepository _repository;

  Future<UseCaseResult<List<SalesCategory>>> execute({
    bool includeInactive = false,
  }) async {
    final categories = await _repository.getAll(
      includeInactive: includeInactive,
    );
    return UseCaseResult.success(categories);
  }
}

String? _validateName(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) {
    return 'Sales category name is required.';
  }
  if (trimmed.length > SalesCategory.maxNameLength) {
    return 'Name cannot exceed ${SalesCategory.maxNameLength} characters.';
  }
  return null;
}

String? _validateDescription(String? description) {
  if (description == null || description.trim().isEmpty) {
    return null;
  }
  final trimmed = description.trim();
  if (trimmed.length > SalesCategory.maxDescriptionLength) {
    return 'Description cannot exceed ${SalesCategory.maxDescriptionLength} characters.';
  }
  return null;
}

