import 'package:uuid/uuid.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/repositories/expense_repository.dart';

typedef _IdGenerator = String Function();
typedef _Clock = DateTime Function();

class ExpenseInput {
  ExpenseInput({
    required this.locationId,
    required this.expenseTypeId,
    required this.amount,
    required this.transactionDate,
    required this.description,
  });

  final String locationId;
  final String expenseTypeId;
  final double amount;
  final DateTime transactionDate;
  final String description;
}

class ExpenseValidationService {
  UseCaseResult<void> validate(ExpenseInput input) {
    if (input.locationId.trim().isEmpty) {
      return UseCaseResult.failure('Location is required.');
    }
    if (input.expenseTypeId.trim().isEmpty) {
      return UseCaseResult.failure('Expense type is required.');
    }
    if (!input.amount.isFinite || input.amount <= 0) {
      return UseCaseResult.failure('Amount must be greater than zero.');
    }
    final trimmedDescription = input.description.trim();
    if (trimmedDescription.isEmpty) {
      return UseCaseResult.failure('Description is required.');
    }
    if (trimmedDescription.length > Expense.maxDescriptionLength) {
      return UseCaseResult.failure(
        'Description cannot exceed ${Expense.maxDescriptionLength} characters.',
      );
    }
    if (input.transactionDate.toUtc().isAfter(DateTime.now().toUtc())) {
      return UseCaseResult.failure('Date cannot be in the future.');
    }
    return UseCaseResult.success(null);
  }
}

class CreateExpenseUseCase {
  CreateExpenseUseCase(
    this._repository,
    this._validator, {
    _IdGenerator? idGenerator,
    _Clock? clock,
  }) : _idGenerator = idGenerator ?? const Uuid().v4,
       _clock = clock ?? (() => DateTime.now().toUtc());

  final ExpenseRepository _repository;
  final ExpenseValidationService _validator;
  final _IdGenerator _idGenerator;
  final _Clock _clock;

  Future<UseCaseResult<Expense>> execute(ExpenseInput input) async {
    final validation = _validator.validate(input);
    if (!validation.isSuccess) {
      return UseCaseResult.failure(validation.error!);
    }
    final now = _clock();
    final expense = Expense(
      id: _idGenerator(),
      locationId: input.locationId.trim(),
      expenseTypeId: input.expenseTypeId.trim(),
      amount: input.amount,
      description: input.description.trim(),
      transactionDate: input.transactionDate.toUtc(),
      createdAt: now,
      updatedAt: now,
    );
    final stored = await _repository.create(expense);
    return UseCaseResult.success(stored);
  }
}

class UpdateExpenseUseCase {
  UpdateExpenseUseCase(this._repository, this._validator, {_Clock? clock})
    : _clock = clock ?? (() => DateTime.now().toUtc());

  final ExpenseRepository _repository;
  final ExpenseValidationService _validator;
  final _Clock _clock;

  Future<UseCaseResult<Expense>> execute({
    required String expenseId,
    required ExpenseInput input,
  }) async {
    final validation = _validator.validate(input);
    if (!validation.isSuccess) {
      return UseCaseResult.failure(validation.error!);
    }
    final existing = await _repository.findById(expenseId);
    if (existing == null) {
      return UseCaseResult.failure('Expense not found.');
    }
    final updated = existing.copyWith(
      locationId: input.locationId.trim(),
      expenseTypeId: input.expenseTypeId.trim(),
      amount: input.amount,
      description: input.description.trim(),
      transactionDate: input.transactionDate.toUtc(),
      updatedAt: _clock(),
    );
    await _repository.update(updated);
    return UseCaseResult.success(updated);
  }
}

class DeleteExpenseUseCase {
  DeleteExpenseUseCase(this._repository);

  final ExpenseRepository _repository;

  Future<UseCaseResult<void>> execute(String expenseId) async {
    final existing = await _repository.findById(expenseId);
    if (existing == null) {
      return UseCaseResult.failure('Expense not found.');
    }
    await _repository.delete(expenseId);
    return UseCaseResult.success(null);
  }
}

class GetExpensesByDateRangeUseCase {
  GetExpensesByDateRangeUseCase(this._repository);

  final ExpenseRepository _repository;

  Future<UseCaseResult<List<Expense>>> execute({
    required DateTime start,
    required DateTime end,
    String? locationId,
    String? expenseTypeId,
    int? limit,
    int? offset,
  }) async {
    if (start.isAfter(end)) {
      return UseCaseResult.failure('Start date must be before end date.');
    }
    final expenses = await _repository.fetchByDateRange(
      start: start,
      end: end,
      locationId: locationId,
      expenseTypeId: expenseTypeId,
      limit: limit,
      offset: offset,
    );
    return UseCaseResult.success(expenses);
  }
}

class GetExpensesByLocationUseCase {
  GetExpensesByLocationUseCase(this._repository);

  final ExpenseRepository _repository;

  Future<UseCaseResult<List<Expense>>> execute(
    String locationId, {
    DateTime? start,
    DateTime? end,
  }) async {
    final trimmed = locationId.trim();
    if (trimmed.isEmpty) {
      return UseCaseResult.failure('Location id is required.');
    }
    if (start != null && end != null && start.isAfter(end)) {
      return UseCaseResult.failure('Start date must be before end date.');
    }
    final expenses = await _repository.fetchByLocation(
      trimmed,
      start: start,
      end: end,
    );
    return UseCaseResult.success(expenses);
  }
}

class GetExpensesByTypeUseCase {
  GetExpensesByTypeUseCase(this._repository);

  final ExpenseRepository _repository;

  Future<UseCaseResult<List<Expense>>> execute(
    String expenseTypeId, {
    DateTime? start,
    DateTime? end,
  }) async {
    final trimmed = expenseTypeId.trim();
    if (trimmed.isEmpty) {
      return UseCaseResult.failure('Expense type id is required.');
    }
    if (start != null && end != null && start.isAfter(end)) {
      return UseCaseResult.failure('Start date must be before end date.');
    }
    final expenses = await _repository.fetchByType(
      trimmed,
      start: start,
      end: end,
    );
    return UseCaseResult.success(expenses);
  }
}
