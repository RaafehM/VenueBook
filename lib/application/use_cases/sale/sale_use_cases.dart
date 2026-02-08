import 'package:uuid/uuid.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/domain/entities/sale.dart';
import 'package:venuebook/domain/repositories/sale_repository.dart';

typedef _IdGenerator = String Function();
typedef _Clock = DateTime Function();

class SaleInput {
  SaleInput({
    required this.locationId,
    required this.amount,
    required this.transactionDate,
    this.categoryId,
    this.notes,
  });

  final String locationId;
  final double amount;
  final DateTime transactionDate;
  final String? categoryId;
  final String? notes;
}

class SaleValidationService {
  UseCaseResult<void> validate(SaleInput input) {
    if (input.locationId.trim().isEmpty) {
      return UseCaseResult.failure('Location is required.');
    }
    if (!input.amount.isFinite || input.amount <= 0) {
      return UseCaseResult.failure('Amount must be greater than zero.');
    }
    final trimmedNotes = input.notes?.trim();
    if (trimmedNotes != null && trimmedNotes.length > Sale.maxNotesLength) {
      return UseCaseResult.failure(
        'Notes cannot exceed ${Sale.maxNotesLength} characters.',
      );
    }
    if (input.transactionDate.toUtc().isAfter(DateTime.now().toUtc())) {
      return UseCaseResult.failure('Date cannot be in the future.');
    }
    return UseCaseResult.success(null);
  }
}

class CreateSaleUseCase {
  CreateSaleUseCase(
    this._repository,
    this._validator, {
    _IdGenerator? idGenerator,
    _Clock? clock,
  }) : _idGenerator = idGenerator ?? const Uuid().v4,
       _clock = clock ?? (() => DateTime.now().toUtc());

  final SaleRepository _repository;
  final SaleValidationService _validator;
  final _IdGenerator _idGenerator;
  final _Clock _clock;

  Future<UseCaseResult<Sale>> execute(SaleInput input) async {
    final validation = _validator.validate(input);
    if (!validation.isSuccess) {
      return UseCaseResult.failure(validation.error!);
    }
    final now = _clock();
    final sale = Sale(
      id: _idGenerator(),
      locationId: input.locationId.trim(),
      amount: input.amount,
      categoryId: input.categoryId?.trim(),
      notes: input.notes?.trim(),
      transactionDate: input.transactionDate.toUtc(),
      createdAt: now,
      updatedAt: now,
    );
    final stored = await _repository.create(sale);
    return UseCaseResult.success(stored);
  }
}

class UpdateSaleUseCase {
  UpdateSaleUseCase(this._repository, this._validator, {_Clock? clock})
    : _clock = clock ?? (() => DateTime.now().toUtc());

  final SaleRepository _repository;
  final SaleValidationService _validator;
  final _Clock _clock;

  Future<UseCaseResult<Sale>> execute({
    required String saleId,
    required SaleInput input,
  }) async {
    final validation = _validator.validate(input);
    if (!validation.isSuccess) {
      return UseCaseResult.failure(validation.error!);
    }
    final existing = await _repository.findById(saleId);
    if (existing == null) {
      return UseCaseResult.failure('Sale not found.');
    }
    final updated = existing.copyWith(
      locationId: input.locationId.trim(),
      amount: input.amount,
      categoryId: input.categoryId?.trim(),
      notes: input.notes?.trim(),
      transactionDate: input.transactionDate.toUtc(),
      updatedAt: _clock(),
    );
    await _repository.update(updated);
    return UseCaseResult.success(updated);
  }
}

class DeleteSaleUseCase {
  DeleteSaleUseCase(this._repository);

  final SaleRepository _repository;

  Future<UseCaseResult<void>> execute(String saleId) async {
    final existing = await _repository.findById(saleId);
    if (existing == null) {
      return UseCaseResult.failure('Sale not found.');
    }
    await _repository.delete(saleId);
    return UseCaseResult.success(null);
  }
}

class GetSalesByDateRangeUseCase {
  GetSalesByDateRangeUseCase(this._repository);

  final SaleRepository _repository;

  Future<UseCaseResult<List<Sale>>> execute({
    required DateTime start,
    required DateTime end,
    String? locationId,
    String? categoryId,
    int? limit,
    int? offset,
  }) async {
    if (start.isAfter(end)) {
      return UseCaseResult.failure('Start date must be before end date.');
    }
    final sales = await _repository.fetchByDateRange(
      start: start,
      end: end,
      locationId: locationId,
      categoryId: categoryId,
      limit: limit,
      offset: offset,
    );
    return UseCaseResult.success(sales);
  }
}

class GetSalesByLocationUseCase {
  GetSalesByLocationUseCase(this._repository);

  final SaleRepository _repository;

  Future<UseCaseResult<List<Sale>>> execute(
    String locationId, {
    DateTime? start,
    DateTime? end,
  }) async {
    final trimmed = locationId.trim();
    if (trimmed.isEmpty) {
      return UseCaseResult.failure('Location id is required.');
    }
    final sales = await _repository.fetchByLocation(
      trimmed,
      start: start,
      end: end,
    );
    return UseCaseResult.success(sales);
  }
}
