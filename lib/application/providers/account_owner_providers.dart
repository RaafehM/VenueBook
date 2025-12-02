import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/providers/profit_providers.dart';
import 'package:venuebook/application/use_cases/account_owner/account_owner_use_cases.dart';
import 'package:venuebook/application/use_cases/owner_withdrawal/owner_withdrawal_use_cases.dart';
import 'package:venuebook/application/use_cases/reports/owner_monthly_summary_use_case.dart';
import 'package:venuebook/domain/repositories/account_owner_repository.dart';
import 'package:venuebook/domain/repositories/owner_withdrawal_repository.dart';
import 'package:venuebook/infrastructure/database/sqlite_account_owner_repository.dart';
import 'package:venuebook/infrastructure/database/sqlite_owner_withdrawal_repository.dart';

import 'location_providers.dart';

final accountOwnerRepositoryProvider = Provider<AccountOwnerRepository>((ref) {
  final database = ref.watch(databaseProvider);
  return SqliteAccountOwnerRepository(database);
});

final createAccountOwnerUseCaseProvider = Provider<CreateAccountOwnerUseCase>((
  ref,
) {
  return CreateAccountOwnerUseCase(ref.watch(accountOwnerRepositoryProvider));
});

final updateAccountOwnerUseCaseProvider = Provider<UpdateAccountOwnerUseCase>((
  ref,
) {
  return UpdateAccountOwnerUseCase(ref.watch(accountOwnerRepositoryProvider));
});

final archiveAccountOwnerUseCaseProvider = Provider<ArchiveAccountOwnerUseCase>(
  (ref) {
    return ArchiveAccountOwnerUseCase(
      ref.watch(accountOwnerRepositoryProvider),
    );
  },
);

final getAccountOwnersUseCaseProvider = Provider<GetAccountOwnersUseCase>((
  ref,
) {
  return GetAccountOwnersUseCase(ref.watch(accountOwnerRepositoryProvider));
});

final ownerWithdrawalRepositoryProvider = Provider<OwnerWithdrawalRepository>((
  ref,
) {
  final database = ref.watch(databaseProvider);
  return SqliteOwnerWithdrawalRepository(database);
});

final ownerWithdrawalValidationProvider =
    Provider<OwnerWithdrawalValidationService>((_) {
      return OwnerWithdrawalValidationService();
    });

final ownerMonthlySummaryUseCaseProvider =
    Provider<OwnerMonthlySummaryUseCase>((ref) {
      return OwnerMonthlySummaryUseCase(
        profitCalculatorService: ref.watch(profitCalculatorServiceProvider),
        accountOwnerRepository: ref.watch(accountOwnerRepositoryProvider),
        ownerWithdrawalRepository: ref.watch(ownerWithdrawalRepositoryProvider),
      );
    });

final createOwnerWithdrawalUseCaseProvider =
    Provider<CreateOwnerWithdrawalUseCase>((ref) {
      return CreateOwnerWithdrawalUseCase(
        ref.watch(ownerWithdrawalRepositoryProvider),
        ref.watch(accountOwnerRepositoryProvider),
        ref.watch(ownerWithdrawalValidationProvider),
      );
    });

final updateOwnerWithdrawalUseCaseProvider =
    Provider<UpdateOwnerWithdrawalUseCase>((ref) {
      return UpdateOwnerWithdrawalUseCase(
        ref.watch(ownerWithdrawalRepositoryProvider),
        ref.watch(accountOwnerRepositoryProvider),
        ref.watch(ownerWithdrawalValidationProvider),
      );
    });

final deleteOwnerWithdrawalUseCaseProvider =
    Provider<DeleteOwnerWithdrawalUseCase>((ref) {
      return DeleteOwnerWithdrawalUseCase(
        ref.watch(ownerWithdrawalRepositoryProvider),
      );
    });

final getWithdrawalsByDateRangeUseCaseProvider =
    Provider<GetWithdrawalsByDateRangeUseCase>((ref) {
      return GetWithdrawalsByDateRangeUseCase(
        ref.watch(ownerWithdrawalRepositoryProvider),
      );
    });

final getWithdrawalsByOwnerUseCaseProvider =
    Provider<GetWithdrawalsByOwnerUseCase>((ref) {
      return GetWithdrawalsByOwnerUseCase(
        ref.watch(ownerWithdrawalRepositoryProvider),
      );
    });
