import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/providers/account_owner_providers.dart';
import 'package:venuebook/application/use_cases/reports/owner_monthly_summary_use_case.dart';
import 'package:venuebook/domain/entities/account_owner.dart';
import 'package:venuebook/presentation/screens/account_owners/account_owner_controller.dart';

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
    final ownersController = ref.read(accountOwnersControllerProvider.notifier);

    // Find the owner by ID
    final owner = ownersState.owners.firstWhere(
      (o) => o.id == ownerId,
      orElse: () => ownersState.owners.first,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(owner.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: ownersState.isLoading
                ? null
                : () async {
                    await ownersController.refresh();
                  },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _OwnerInfoCard(owner: owner),
            const SizedBox(height: 16),
            _MonthlySummarySection(ownerId: ownerId),
          ],
        ),
      ),
    );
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



