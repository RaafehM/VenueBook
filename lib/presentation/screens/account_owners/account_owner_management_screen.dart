import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/use_cases/account_owner/account_owner_use_cases.dart';
import 'package:venuebook/application/use_cases/owner_withdrawal/owner_withdrawal_use_cases.dart';
import 'package:venuebook/domain/entities/account_owner.dart';
import 'package:venuebook/domain/entities/owner_withdrawal.dart';
import 'package:venuebook/presentation/screens/account_owners/account_owner_controller.dart';
import 'package:venuebook/presentation/screens/account_owners/owner_withdrawal_controller.dart';
import 'package:venuebook/presentation/screens/account_owners/widgets/account_owner_form_dialog.dart';
import 'package:venuebook/presentation/screens/account_owners/widgets/account_owner_list_view.dart';
import 'package:venuebook/presentation/screens/account_owners/widgets/owner_withdrawal_form_dialog.dart';
import 'package:venuebook/presentation/screens/account_owners/widgets/owner_withdrawal_history_view.dart';

class AccountOwnerManagementScreen extends ConsumerWidget {
  const AccountOwnerManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ownersState = ref.watch(accountOwnersControllerProvider);
    final ownersController = ref.read(accountOwnersControllerProvider.notifier);
    final withdrawalsState = ref.watch(ownerWithdrawalsControllerProvider);
    final withdrawalsController = ref.read(
      ownerWithdrawalsControllerProvider.notifier,
    );
    final hasActiveOwners = ownersState.owners.any((owner) => owner.isActive);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Account Owners & Withdrawals'),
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
          if (ownersState.errorMessage != null)
            _ErrorBanner(
              message: ownersState.errorMessage!,
              onDismissed: ownersController.dismissError,
            ),
          if (withdrawalsState.errorMessage != null)
            _ErrorBanner(
              message: withdrawalsState.errorMessage!,
              onDismissed: withdrawalsController.dismissError,
            ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 1100;
                if (isWide) {
                  return Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: AccountOwnerListView(
                          owners: ownersState.owners,
                          isLoading: ownersState.isLoading,
                          selectedOwnerId: ownersState.selectedOwnerId,
                          totalsByOwner: withdrawalsState.totalsByOwner,
                          onSelect: ownersController.selectOwner,
                          onCreateRequest: () => _handleCreateOwner(
                            context,
                            ownersController,
                            withdrawalsController,
                          ),
                          onEdit: (owner) => _handleEditOwner(
                            context,
                            ownersController,
                            withdrawalsController,
                            owner,
                          ),
                          onArchive: (owner) => _handleArchiveOwner(
                            context,
                            ownersController,
                            withdrawalsController,
                            owner,
                          ),
                        ),
                      ),
                      const VerticalDivider(width: 1),
                      Expanded(
                        flex: 3,
                        child: _WithdrawalsPanel(
                          withdrawalsState: withdrawalsState,
                          ownersState: ownersState,
                          controller: withdrawalsController,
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
                  );
                }

                return Column(
                  children: [
                    Expanded(
                      child: AccountOwnerListView(
                        owners: ownersState.owners,
                        isLoading: ownersState.isLoading,
                        selectedOwnerId: ownersState.selectedOwnerId,
                        totalsByOwner: withdrawalsState.totalsByOwner,
                        onSelect: ownersController.selectOwner,
                        onCreateRequest: () => _handleCreateOwner(
                          context,
                          ownersController,
                          withdrawalsController,
                        ),
                        onEdit: (owner) => _handleEditOwner(
                          context,
                          ownersController,
                          withdrawalsController,
                          owner,
                        ),
                        onArchive: (owner) => _handleArchiveOwner(
                          context,
                          ownersController,
                          withdrawalsController,
                          owner,
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: _WithdrawalsPanel(
                        withdrawalsState: withdrawalsState,
                        ownersState: ownersState,
                        controller: withdrawalsController,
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
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleCreateOwner(
    BuildContext context,
    AccountOwnersController controller,
    OwnerWithdrawalsController withdrawalsController,
  ) async {
    final result = await showAccountOwnerFormDialog(context: context);
    if (result == null) {
      return;
    }
    final command = CreateAccountOwnerCommand(name: result.name);
    final response = await controller.createOwner(command);
    _showSnackBarForResult(
      context,
      response,
      successMessage: 'Account owner created successfully.',
    );
    if (response.isSuccess) {
      await withdrawalsController.refresh();
    }
  }

  Future<void> _handleEditOwner(
    BuildContext context,
    AccountOwnersController controller,
    OwnerWithdrawalsController withdrawalsController,
    AccountOwner owner,
  ) async {
    final result = await showAccountOwnerFormDialog(
      context: context,
      initialOwner: owner,
    );
    if (result == null) {
      return;
    }
    final command = UpdateAccountOwnerCommand(
      id: owner.id,
      name: result.name,
      isActive: result.isActive,
    );
    final response = await controller.updateOwner(command);
    _showSnackBarForResult(
      context,
      response,
      successMessage: 'Account owner updated.',
    );
    if (response.isSuccess) {
      await withdrawalsController.refresh();
    }
  }

  Future<void> _handleArchiveOwner(
    BuildContext context,
    AccountOwnersController controller,
    OwnerWithdrawalsController withdrawalsController,
    AccountOwner owner,
  ) async {
    final confirm =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Archive owner'),
            content: Text(
              'Archive ${owner.name}? They will no longer be selectable for new withdrawals.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Archive'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirm) {
      return;
    }
    final response = await controller.archiveOwner(owner.id);
    _showSnackBarForResult(
      context,
      response,
      successMessage: '${owner.name} archived.',
    );
    if (response.isSuccess) {
      await withdrawalsController.refresh();
    }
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
        const SnackBar(content: Text('Add an active owner first.')),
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

class _WithdrawalsPanel extends StatelessWidget {
  const _WithdrawalsPanel({
    required this.withdrawalsState,
    required this.ownersState,
    required this.controller,
    required this.onEdit,
    required this.onDelete,
  });

  final OwnerWithdrawalsState withdrawalsState;
  final AccountOwnersState ownersState;
  final OwnerWithdrawalsController controller;
  final OwnerWithdrawalCallback onEdit;
  final OwnerWithdrawalCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxHeaderHeight = constraints.maxHeight.isFinite
            ? constraints.maxHeight * 0.5
            : double.infinity;
        return Column(
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeaderHeight),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Withdrawal History',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    _FiltersRow(
                      ownersState: ownersState,
                      withdrawalsState: withdrawalsState,
                      controller: controller,
                    ),
                    const SizedBox(height: 12),
                    _TotalsCard(withdrawalsState: withdrawalsState),
                  ],
                ),
              ),
            ),
            Expanded(
              child: OwnerWithdrawalHistoryView(
                withdrawals: withdrawalsState.withdrawals,
                isLoading: withdrawalsState.isLoading,
                ownerNameResolver: withdrawalsState.ownerNameFor,
                onEdit: onEdit,
                onDelete: onDelete,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _FiltersRow extends StatelessWidget {
  const _FiltersRow({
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

    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: [
        _FilterDateChip(
          label: 'Start',
          date: withdrawalsState.filterStart ?? DateTime.now(),
          onChanged: (date) async {
            controller.setFilters(start: date);
            await controller.refresh();
          },
        ),
        _FilterDateChip(
          label: 'End',
          date: withdrawalsState.filterEnd ?? DateTime.now(),
          onChanged: (date) async {
            controller.setFilters(end: date);
            await controller.refresh();
          },
        ),
        SizedBox(
          width: 220,
          child: DropdownButtonFormField<String?>(
            value: withdrawalsState.ownerId,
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
        ),
        TextButton(
          onPressed: () async {
            controller.setFilters(
              start: DateTime.now().toUtc().subtract(const Duration(days: 7)),
              end: DateTime.now().toUtc(),
              ownerId: null,
            );
            await controller.refresh();
          },
          child: const Text('Reset filters'),
        ),
      ],
    );
  }
}

class _FilterDateChip extends StatelessWidget {
  const _FilterDateChip({
    required this.label,
    required this.date,
    required this.onChanged,
  });

  final String label;
  final DateTime date;
  final Future<void> Function(DateTime value) onChanged;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text('$label: ${date.toLocal().toString().split(' ').first}'),
      avatar: const Icon(Icons.calendar_today, size: 18),
      onPressed: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date,
          firstDate: DateTime(2015),
          lastDate: DateTime.now(),
        );
        if (picked != null) {
          await onChanged(picked);
        }
      },
    );
  }
}

class _TotalsCard extends StatelessWidget {
  const _TotalsCard({required this.withdrawalsState});

  final OwnerWithdrawalsState withdrawalsState;

  @override
  Widget build(BuildContext context) {
    final totals = withdrawalsState.totalsByOwner.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: totals.isEmpty
            ? const Text('No withdrawals in this range.')
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Totals by owner',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  ...totals.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              withdrawalsState.ownerNameFor(entry.key) ??
                                  entry.key,
                            ),
                          ),
                          Text('${entry.value.toStringAsFixed(2)} AED'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onDismissed});

  final String message;
  final VoidCallback onDismissed;

  @override
  Widget build(BuildContext context) {
    return MaterialBanner(
      backgroundColor: Theme.of(context).colorScheme.errorContainer,
      content: Text(
        message,
        style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
      ),
      actions: [
        TextButton(onPressed: onDismissed, child: const Text('DISMISS')),
      ],
    );
  }
}
