import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/providers/account_owner_providers.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/use_cases/reports/owner_monthly_summary_use_case.dart';
import 'package:venuebook/domain/entities/account_owner.dart';
import 'package:venuebook/domain/entities/owner_withdrawal.dart';
import 'package:venuebook/presentation/screens/account_owners/account_owner_controller.dart';
import 'package:venuebook/presentation/screens/account_owners/owner_withdrawal_controller.dart';
import 'package:venuebook/presentation/screens/account_owners/widgets/owner_withdrawal_form_dialog.dart';
import 'package:venuebook/presentation/screens/account_owners/widgets/owner_withdrawal_history_view.dart';
import 'package:venuebook/presentation/widgets/filters/date_range_filter_chip.dart';

/// Mobile-only screen for displaying owner details and withdrawals.
///
/// This screen is used on mobile platforms where navigation-based layout
/// is preferred over side-by-side layouts.
class OwnerDetailsScreen extends ConsumerWidget {
  const OwnerDetailsScreen({
    super.key,
    required this.ownerId,
  });

  final String ownerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ownersState = ref.watch(accountOwnersControllerProvider);
    final withdrawalsState = ref.watch(ownerWithdrawalsControllerProvider);
    final ownersController = ref.read(accountOwnersControllerProvider.notifier);
    final withdrawalsController = ref.read(
      ownerWithdrawalsControllerProvider.notifier,
    );

    // Find the owner by ID
    final owner = ownersState.owners.firstWhere(
      (o) => o.id == ownerId,
      orElse: () => ownersState.owners.first,
    );

    final hasActiveOwners = ownersState.owners.any((o) => o.isActive);

    return Scaffold(
      appBar: AppBar(
        title: Text(owner.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: ownersState.isLoading || withdrawalsState.isLoading
                ? null
                : () async {
                    await ownersController.refresh();
                    await withdrawalsController.refresh();
                  },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-owner-details',
        onPressed: withdrawalsState.isSaving || !hasActiveOwners
            ? null
            : () => _handleCreateWithdrawal(
                context,
                ownersState,
                withdrawalsController,
              ),
        icon: const Icon(Icons.account_balance_wallet_outlined),
        label: const Text('Record Withdrawal'),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _OwnerInfoCard(owner: owner),
                  const SizedBox(height: 16),
                  _MonthlySummarySection(ownerId: ownerId),
                  const SizedBox(height: 16),
                  _WithdrawalsFilters(
                    ownersState: ownersState,
                    withdrawalsState: withdrawalsState,
                    controller: withdrawalsController,
                  ),
                  const SizedBox(height: 16),
                  _TotalsCard(withdrawalsState: withdrawalsState),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: OwnerWithdrawalHistoryView(
              withdrawals: withdrawalsState.withdrawals,
              isLoading: withdrawalsState.isLoading,
              ownerNameResolver: withdrawalsState.ownerNameFor,
              onEdit: (withdrawal) => _handleEditWithdrawal(
                context,
                withdrawalsController,
                withdrawal,
                ownersState,
              ),
              onDelete: (withdrawal) => _handleDeleteWithdrawal(
                context,
                withdrawalsController,
                withdrawal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleCreateWithdrawal(
    BuildContext context,
    AccountOwnersState ownersState,
    OwnerWithdrawalsController controller,
  ) async {
    final ownerMap = {
      for (final owner in ownersState.owners.where((o) => o.isActive))
        owner.id: owner.name,
    };
    if (ownerMap.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No active owners available for withdrawal.'),
        ),
      );
      return;
    }
    final result = await showOwnerWithdrawalFormDialog(
      context: context,
      ownerNames: ownerMap,
    );
    if (result == null) {
      return;
    }
    final response = await controller.createWithdrawal(result);
    _showSnackBarForResult(
      context,
      response,
      successMessage: 'Withdrawal recorded.',
    );
  }

  Future<void> _handleEditWithdrawal(
    BuildContext context,
    OwnerWithdrawalsController controller,
    OwnerWithdrawal withdrawal,
    AccountOwnersState ownersState,
  ) async {
    final ownerMap = {
      for (final owner in ownersState.owners.where((o) => o.isActive))
        owner.id: owner.name,
    };
    AccountOwner? matchingOwner;
    for (final owner in ownersState.owners) {
      if (owner.id == withdrawal.accountOwnerId) {
        matchingOwner = owner;
        break;
      }
    }
    final fallbackName = matchingOwner?.name ?? withdrawal.accountOwnerId;
    if (!ownerMap.containsKey(withdrawal.accountOwnerId)) {
      ownerMap[withdrawal.accountOwnerId] = fallbackName;
    }
    final result = await showOwnerWithdrawalFormDialog(
      context: context,
      ownerNames: ownerMap,
      initialWithdrawal: withdrawal,
    );
    if (result == null) {
      return;
    }
    final response = await controller.updateWithdrawal(withdrawal.id, result);
    _showSnackBarForResult(
      context,
      response,
      successMessage: 'Withdrawal updated.',
    );
  }

  Future<void> _handleDeleteWithdrawal(
    BuildContext context,
    OwnerWithdrawalsController controller,
    OwnerWithdrawal withdrawal,
  ) async {
    final confirm =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete withdrawal'),
            content: Text(
              'Delete the withdrawal recorded on '
              '${withdrawal.withdrawalDate.toLocal().toString().split(' ').first}?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirm) {
      return;
    }
    final response = await controller.deleteWithdrawal(withdrawal.id);
    _showSnackBarForResult(
      context,
      response,
      successMessage: 'Withdrawal deleted.',
    );
  }

  void _showSnackBarForResult<T>(
    BuildContext context,
    UseCaseResult<T> result, {
    required String successMessage,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    if (result.isSuccess) {
      messenger.showSnackBar(SnackBar(content: Text(successMessage)));
    } else if (result.error != null) {
      messenger.showSnackBar(SnackBar(content: Text(result.error!)));
    }
  }
}

class _OwnerInfoCard extends StatelessWidget {
  const _OwnerInfoCard({required this.owner});

  final AccountOwner owner;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    owner.name,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                Chip(
                  label: Text(owner.isActive ? 'Active' : 'Archived'),
                  avatar: Icon(
                    owner.isActive ? Icons.check_circle : Icons.archive,
                    size: 16,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _WithdrawalsFilters extends StatelessWidget {
  const _WithdrawalsFilters({
    required this.ownersState,
    required this.withdrawalsState,
    required this.controller,
  });

  final AccountOwnersState ownersState;
  final OwnerWithdrawalsState withdrawalsState;
  final OwnerWithdrawalsController controller;

  @override
  Widget build(BuildContext context) {
    final ownerItems = ownersState.owners
        .map(
          (owner) => DropdownMenuItem<String?>(
            value: owner.id,
            child: Text(owner.name),
          ),
        )
        .toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DateRangeFilterChip(
              range: resolveLocalRange(
                withdrawalsState.filterStart,
                withdrawalsState.filterEnd,
              ),
              onRangeChanged: (picked) async {
                controller.setFilters(
                  start: rangeStartUtc(picked.start),
                  end: rangeEndUtc(picked.end),
                );
                await controller.refresh();
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              initialValue: withdrawalsState.ownerId,
              decoration: const InputDecoration(labelText: 'Owner filter'),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('All owners'),
                ),
                ...ownerItems,
              ],
              onChanged: (value) async {
                controller.setFilters(ownerId: value);
                await controller.refresh();
              },
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final now = DateTime.now();
                controller.setFilters(
                  start: rangeStartUtc(now.subtract(const Duration(days: 7))),
                  end: rangeEndUtc(now),
                  ownerId: null,
                );
                await controller.refresh();
              },
              icon: const Icon(Icons.filter_alt_off_outlined),
              label: const Text('Reset filters'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthlySummarySection extends ConsumerStatefulWidget {
  const _MonthlySummarySection({required this.ownerId});

  final String ownerId;

  @override
  ConsumerState<_MonthlySummarySection> createState() =>
      _MonthlySummarySectionState();
}

class _MonthlySummarySectionState
    extends ConsumerState<_MonthlySummarySection> {
  late int _selectedYear;
  late int _selectedMonth;
  OwnerMonthlySummary? _summary;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedYear = now.year;
    _selectedMonth = now.month;
    _loadSummary();
  }

  Future<void> _loadSummary() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final useCase = ref.read(ownerMonthlySummaryUseCaseProvider);
    final result = await useCase.execute(
      year: _selectedYear,
      month: _selectedMonth,
      ownerId: widget.ownerId,
    );

    setState(() {
      _isLoading = false;
      if (result.isSuccess) {
        _summary = result.data;
        _errorMessage = null;
      } else {
        _errorMessage = result.error;
        _summary = null;
      }
    });
  }

  Future<void> _selectMonth() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(_selectedYear, _selectedMonth),
      firstDate: DateTime(now.year - 5, 1, 1),
      lastDate: now,
      initialDatePickerMode: DatePickerMode.year,
    );

    if (picked != null) {
      setState(() {
        _selectedYear = picked.year;
        _selectedMonth = picked.month;
      });
      await _loadSummary();
    }
  }

  @override
  Widget build(BuildContext context) {
    final entry = _summary?.entries.firstWhere(
      (e) => e.ownerId == widget.ownerId,
      orElse: () => _summary?.entries.first ?? _emptyEntry(),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Monthly Summary',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _selectMonth,
                  icon: const Icon(Icons.calendar_today, size: 16),
                  label: Text(
                    '${_monthName(_selectedMonth)} $_selectedYear',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else if (_errorMessage != null)
              Text(
                _errorMessage!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                ),
              )
            else if (entry == null || entry.overallShare == 0)
              const Text('No share data for this month.')
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (entry.locationShares.isNotEmpty) ...[
                    Text(
                      'Per-Location Shares',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    ...entry.locationShares.map(
                      (locationShare) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(locationShare.locationName),
                            ),
                            Text(
                              _formatCurrency(locationShare.shareAmount),
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Divider(),
                  ],
                  _SummaryRow(
                    label: 'Overall Share',
                    amount: entry.overallShare,
                    isBold: true,
                  ),
                  _SummaryRow(
                    label: 'Total Withdrawals',
                    amount: entry.totalWithdrawals,
                  ),
                  const Divider(),
                  _SummaryRow(
                    label: 'Net Amount Owed',
                    amount: entry.netAmountOwed,
                    isBold: true,
                    isPrimary: true,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  OwnerMonthlySummaryEntry _emptyEntry() {
    return OwnerMonthlySummaryEntry(
      ownerId: widget.ownerId,
      ownerName: '',
      locationShares: const [],
      overallShare: 0,
      totalWithdrawals: 0,
      netAmountOwed: 0,
    );
  }

  String _monthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[month - 1];
  }

  String _formatCurrency(double amount) => '${amount.toStringAsFixed(2)} AED';
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.amount,
    this.isBold = false,
    this.isPrimary = false,
  });

  final String label;
  final double amount;
  final bool isBold;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textStyle = isBold
        ? theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)
        : theme.textTheme.bodyLarge;
    final amountStyle = isPrimary
        ? textStyle?.copyWith(color: theme.colorScheme.primary)
        : textStyle;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: textStyle),
          Text(
            '${amount.toStringAsFixed(2)} AED',
            style: amountStyle,
          ),
        ],
      ),
    );
  }
}

class _TotalsCard extends StatelessWidget {
  const _TotalsCard({required this.withdrawalsState});

  final OwnerWithdrawalsState withdrawalsState;

  @override
  Widget build(BuildContext context) {
    final total = withdrawalsState.withdrawals.fold<double>(
      0,
      (sum, w) => sum + w.amount,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Total Withdrawals',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              '${total.toStringAsFixed(2)} AED',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}


