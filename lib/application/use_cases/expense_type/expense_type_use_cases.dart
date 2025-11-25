import 'package:uuid/uuid.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/domain/entities/expense_type.dart';
import 'package:venuebook/domain/repositories/expense_type_repository.dart';

typedef _Clock = DateTime Function();
typedef _IdGenerator = String Function();

class CreateExpenseTypeCommand {
  CreateExpenseTypeCommand({required this.name});

  final String name;
}

class UpdateExpenseTypeCommand {
  UpdateExpenseTypeCommand({
    required this.id,
    required this.name,
    this.isActive = true,
  });

  final String id;
  final String name;
  final bool isActive;
}

class CreateExpenseTypeUseCase {
  CreateExpenseTypeUseCase(
    this._repository, {
    _IdGenerator? idGenerator,
    _Clock? clock,
  }) : _idGenerator = idGenerator ?? const Uuid().v4,
       _clock = clock ?? (() => DateTime.now().toUtc());

  final ExpenseTypeRepository _repository;
  final _IdGenerator _idGenerator;
  final _Clock _clock;

  Future<UseCaseResult<ExpenseType>> execute(
    CreateExpenseTypeCommand command,
  ) async {
    final validation = _validateName(command.name);
    if (validation != null) {
      return UseCaseResult.failure(validation);
    }

    final trimmedName = command.name.trim();
    final exists = await _repository.nameExists(trimmedName);
    if (exists) {
      return UseCaseResult.failure(
        'An expense type with that name already exists.',
      );
    }

    final now = _clock();
    final expenseType = ExpenseType(
      id: _idGenerator(),
      name: trimmedName,
      createdAt: now,
      updatedAt: now,
    );
    final stored = await _repository.create(expenseType);
    return UseCaseResult.success(stored);
  }
}

class UpdateExpenseTypeUseCase {
  UpdateExpenseTypeUseCase(this._repository, {_Clock? clock})
      : _clock = clock ?? (() => DateTime.now().toUtc());

  final ExpenseTypeRepository _repository;
  final _Clock _clock;

  Future<UseCaseResult<ExpenseType>> execute(
    UpdateExpenseTypeCommand command,
  ) async {
    final validation = _validateName(command.name);
    if (validation != null) {
      return UseCaseResult.failure(validation);
    }

    final existing = await _repository.findById(command.id);
    if (existing == null) {
      return UseCaseResult.failure(
        'Expense type ${command.id} was not found.',
      );
    }

    final trimmedName = command.name.trim();
    final nameTaken = await _repository.nameExists(
      trimmedName,
      excludingId: command.id,
    );
    if (nameTaken) {
      return UseCaseResult.failure(
        'A different expense type already uses that name.',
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

class ArchiveExpenseTypeUseCase {
  ArchiveExpenseTypeUseCase(this._repository);

  final ExpenseTypeRepository _repository;

  Future<UseCaseResult<void>> execute(String id) async {
    final existing = await _repository.findById(id);
    if (existing == null) {
      return UseCaseResult.failure('Expense type $id was not found.');
    }
    await _repository.archive(id);
    return UseCaseResult.success(null);
  }
}

class GetExpenseTypesUseCase {
  GetExpenseTypesUseCase(this._repository);

  final ExpenseTypeRepository _repository;

  Future<UseCaseResult<List<ExpenseType>>> execute({
    bool includeInactive = false,
  }) async {
    final types = await _repository.fetchTypes(includeInactive: includeInactive);
    return UseCaseResult.success(types);
  }
}

String? _validateName(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) {
    return 'Expense type name is required.';
  }
  if (trimmed.length > ExpenseType.maxNameLength) {
    return 'Name cannot exceed ${ExpenseType.maxNameLength} characters.';
  }
  return null;
}

