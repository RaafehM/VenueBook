import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/services/profit_calculator_service.dart';
import 'package:venuebook/domain/repositories/account_owner_repository.dart';
import 'package:venuebook/domain/repositories/owner_withdrawal_repository.dart';

/// Use case for calculating monthly summary of owner shares and withdrawals.
class OwnerMonthlySummaryUseCase {
  OwnerMonthlySummaryUseCase({
    required this.profitCalculatorService,
    required this.accountOwnerRepository,
    required this.ownerWithdrawalRepository,
  });

  final ProfitCalculatorService profitCalculatorService;
  final AccountOwnerRepository accountOwnerRepository;
  final OwnerWithdrawalRepository ownerWithdrawalRepository;

  /// Calculates monthly summary for all owners or a specific owner.
  ///
  /// Returns per-location shares, overall share, withdrawals, and net amount owed.
  Future<UseCaseResult<OwnerMonthlySummary>> execute({
    required int year,
    required int month,
    String? ownerId,
  }) async {
    try {
      // Calculate date range for the month
      final start = DateTime(year, month, 1);
      final end = _lastDayOfMonth(year, month);

      // Get profit calculation for the month
      final profitResult = await profitCalculatorService.calculate(
        start: start,
        end: end,
      );

      if (!profitResult.isSuccess) {
        return UseCaseResult.failure(profitResult.error!);
      }

      final profitData = profitResult.data!;

      // Get all owners or specific owner
      final owners = ownerId != null
          ? [await accountOwnerRepository.findById(ownerId)]
          : await accountOwnerRepository.fetchOwners(includeInactive: false);

      final ownerSummaries = <OwnerMonthlySummaryEntry>[];

      for (final owner in owners) {
        if (owner == null) continue;

        // Get withdrawals for this owner in the month
        final withdrawals = await ownerWithdrawalRepository.fetchByDateRange(
          start: start,
          end: end,
          ownerId: owner.id,
        );

        final totalWithdrawals = withdrawals.fold<double>(
          0,
          (sum, withdrawal) => sum + withdrawal.amount,
        );

        // Calculate per-location shares
        final locationShares = <LocationShareEntry>[];
        double overallShare = 0.0;

        for (final breakdown in profitData.locationBreakdowns) {
          // Find allocations for this owner
          final ownerAllocations = breakdown.ownerAllocations.where(
            (allocation) =>
                allocation.accountOwnerId == owner.id ||
                (allocation.accountOwnerId == null &&
                    allocation.ownerName == owner.name),
          );

          double locationShare = 0.0;
          for (final allocation in ownerAllocations) {
            locationShare += allocation.amount;
            overallShare += allocation.amount;
          }

          if (locationShare > 0) {
            locationShares.add(
              LocationShareEntry(
                locationId: breakdown.locationId,
                locationName: breakdown.locationName,
                shareAmount: locationShare,
              ),
            );
          }
        }

        final netAmountOwed = overallShare - totalWithdrawals;

        ownerSummaries.add(
          OwnerMonthlySummaryEntry(
            ownerId: owner.id,
            ownerName: owner.name,
            locationShares: locationShares,
            overallShare: overallShare,
            totalWithdrawals: totalWithdrawals,
            netAmountOwed: netAmountOwed,
          ),
        );
      }

      return UseCaseResult.success(
        OwnerMonthlySummary(
          year: year,
          month: month,
          entries: ownerSummaries,
        ),
      );
    } catch (error) {
      return UseCaseResult.failure(
        'Failed to calculate monthly summary: ${error.toString()}',
      );
    }
  }

  DateTime _lastDayOfMonth(int year, int month) {
    final firstDayNextMonth = month >= 12
        ? DateTime(year + 1, 1, 1)
        : DateTime(year, month + 1, 1);
    return firstDayNextMonth.subtract(const Duration(milliseconds: 1));
  }
}

/// Monthly summary for all owners or a specific owner.
class OwnerMonthlySummary {
  const OwnerMonthlySummary({
    required this.year,
    required this.month,
    required this.entries,
  });

  final int year;
  final int month;
  final List<OwnerMonthlySummaryEntry> entries;
}

/// Summary entry for a single owner.
class OwnerMonthlySummaryEntry {
  const OwnerMonthlySummaryEntry({
    required this.ownerId,
    required this.ownerName,
    required this.locationShares,
    required this.overallShare,
    required this.totalWithdrawals,
    required this.netAmountOwed,
  });

  final String ownerId;
  final String ownerName;
  final List<LocationShareEntry> locationShares;
  final double overallShare;
  final double totalWithdrawals;
  final double netAmountOwed;
}

/// Per-location share entry.
class LocationShareEntry {
  const LocationShareEntry({
    required this.locationId,
    required this.locationName,
    required this.shareAmount,
  });

  final String locationId;
  final String locationName;
  final double shareAmount;
}

