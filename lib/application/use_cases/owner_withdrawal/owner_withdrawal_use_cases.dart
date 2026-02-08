import 'package:uuid/uuid.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/domain/entities/owner_withdrawal.dart';
import 'package:venuebook/domain/repositories/account_owner_repository.dart';
import 'package:venuebook/domain/repositories/owner_withdrawal_repository.dart';

typedef _Clock = DateTime Function();
typedef _IdGenerator = String Function();

class OwnerWithdrawalInput {
  OwnerWithdrawalInput({
    required this.accountOwnerId,
    required this.amount,
    required this.purpose,
    required this.withdrawalDate,
    this.deductByShares = false,
  });

  final String accountOwnerId;
  final double amount;
  final String purpose;
  final DateTime withdrawalDate;
  final bool deductByShares;
}

class OwnerWithdrawalValidationService {
  UseCaseResult<void> validate(OwnerWithdrawalInput input) {
    final trimmedOwner = input.accountOwnerId.trim();
    if (trimmedOwner.isEmpty) {
      return UseCaseResult.failure('Account owner is required.');
    }
    if (!input.amount.isFinite || input.amount <= 0) {
      return UseCaseResult.failure('Amount must be greater than zero.');
    }
    final trimmedPurpose = input.purpose.trim();
    if (trimmedPurpose.isEmpty) {
      return UseCaseResult.failure('Purpose is required.');
    }
    if (trimmedPurpose.length > OwnerWithdrawal.maxPurposeLength) {
      return UseCaseResult.failure(
        'Purpose cannot exceed ${OwnerWithdrawal.maxPurposeLength} characters.',
      );
    }
    if (input.withdrawalDate.toUtc().isAfter(DateTime.now().toUtc())) {
      return UseCaseResult.failure('Withdrawal date cannot be in the future.');
    }
    return UseCaseResult.success(null);
  }
}

class CreateOwnerWithdrawalUseCase {
  CreateOwnerWithdrawalUseCase(
    this._withdrawalRepository,
    this._ownerRepository,
    this._validator, {
    _IdGenerator? idGenerator,
    _Clock? clock,
  }) : _idGenerator = idGenerator ?? const Uuid().v4,
       _clock = clock ?? (() => DateTime.now().toUtc());

  final OwnerWithdrawalRepository _withdrawalRepository;
  final AccountOwnerRepository _ownerRepository;
  final OwnerWithdrawalValidationService _validator;
  final _IdGenerator _idGenerator;
  final _Clock _clock;

  Future<UseCaseResult<OwnerWithdrawal>> execute(
    OwnerWithdrawalInput input,
  ) async {
    final validation = _validator.validate(input);
    if (!validation.isSuccess) {
      return UseCaseResult.failure(validation.error!);
    }
    final trimmedOwnerId = input.accountOwnerId.trim();
    final owner = await _ownerRepository.findById(trimmedOwnerId);
    if (owner == null) {
      return UseCaseResult.failure('Selected account owner was not found.');
    }
    if (!owner.isActive) {
      return UseCaseResult.failure(
        'Withdrawals cannot be recorded for an archived owner.',
      );
    }

    final now = _clock();
    final withdrawal = OwnerWithdrawal(
      id: _idGenerator(),
      accountOwnerId: trimmedOwnerId,
      amount: input.amount,
      purpose: input.purpose.trim(),
      withdrawalDate: input.withdrawalDate.toUtc(),
      createdAt: now,
      updatedAt: now,
      deductByShares: input.deductByShares,
    );
    final stored = await _withdrawalRepository.create(withdrawal);
    return UseCaseResult.success(stored);
  }
}

class UpdateOwnerWithdrawalUseCase {
  UpdateOwnerWithdrawalUseCase(
    this._withdrawalRepository,
    this._ownerRepository,
    this._validator, {
    _Clock? clock,
  }) : _clock = clock ?? (() => DateTime.now().toUtc());

  final OwnerWithdrawalRepository _withdrawalRepository;
  final AccountOwnerRepository _ownerRepository;
  final OwnerWithdrawalValidationService _validator;
  final _Clock _clock;

  Future<UseCaseResult<OwnerWithdrawal>> execute({
    required String withdrawalId,
    required OwnerWithdrawalInput input,
  }) async {
    final validation = _validator.validate(input);
    if (!validation.isSuccess) {
      return UseCaseResult.failure(validation.error!);
    }

    final existing = await _withdrawalRepository.findById(withdrawalId);
    if (existing == null) {
      return UseCaseResult.failure('Withdrawal not found.');
    }
    final trimmedOwnerId = input.accountOwnerId.trim();
    final owner = await _ownerRepository.findById(trimmedOwnerId);
    if (owner == null) {
      return UseCaseResult.failure('Selected account owner was not found.');
    }
    if (!owner.isActive) {
      return UseCaseResult.failure(
        'Withdrawals cannot be recorded for an archived owner.',
      );
    }

    final updated = existing.copyWith(
      accountOwnerId: trimmedOwnerId,
      amount: input.amount,
      purpose: input.purpose.trim(),
      withdrawalDate: input.withdrawalDate.toUtc(),
      deductByShares: input.deductByShares,
      updatedAt: _clock(),
    );
    await _withdrawalRepository.update(updated);
    return UseCaseResult.success(updated);
  }
}

class DeleteOwnerWithdrawalUseCase {
  DeleteOwnerWithdrawalUseCase(this._withdrawalRepository);

  final OwnerWithdrawalRepository _withdrawalRepository;

  Future<UseCaseResult<void>> execute(String id) async {
    final existing = await _withdrawalRepository.findById(id);
    if (existing == null) {
      return UseCaseResult.failure('Withdrawal not found.');
    }
    await _withdrawalRepository.delete(id);
    return UseCaseResult.success(null);
  }
}

class GetWithdrawalsByDateRangeUseCase {
  GetWithdrawalsByDateRangeUseCase(this._repository);

  final OwnerWithdrawalRepository _repository;

  Future<UseCaseResult<List<OwnerWithdrawal>>> execute({
    required DateTime start,
    required DateTime end,
    String? ownerId,
  }) async {
    if (start.isAfter(end)) {
      return UseCaseResult.failure('Start date must be before end date.');
    }
    final withdrawals = await _repository.fetchByDateRange(
      start: start,
      end: end,
      ownerId: ownerId?.trim().isEmpty ?? true ? null : ownerId!.trim(),
    );
    return UseCaseResult.success(withdrawals);
  }
}

class GetWithdrawalsByOwnerUseCase {
  GetWithdrawalsByOwnerUseCase(this._repository);

  final OwnerWithdrawalRepository _repository;

  Future<UseCaseResult<List<OwnerWithdrawal>>> execute(
    String ownerId, {
    DateTime? start,
    DateTime? end,
  }) async {
    final trimmed = ownerId.trim();
    if (trimmed.isEmpty) {
      return UseCaseResult.failure('Account owner id is required.');
    }
    final withdrawals = await _repository.fetchByOwner(
      trimmed,
      start: start,
      end: end,
    );
    return UseCaseResult.success(withdrawals);
  }
}
