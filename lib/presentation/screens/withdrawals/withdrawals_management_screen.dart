import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/domain/entities/account_owner.dart';
import 'package:venuebook/domain/entities/owner_withdrawal.dart';
import 'package:venuebook/presentation/screens/account_owners/account_owner_controller.dart';
import 'package:venuebook/presentation/screens/account_owners/owner_withdrawal_controller.dart';
import 'package:venuebook/presentation/screens/account_owners/widgets/owner_withdrawal_form_dialog.dart';
import 'package:venuebook/presentation/screens/withdrawals/widgets/withdrawals_history_view.dart';
import 'package:venuebook/presentation/screens/withdrawals/widgets/withdrawals_filters.dart';
import 'package:venuebook/presentation/screens/withdrawals/widgets/withdrawals_total_card.dart';
import 'package:venuebook/presentation/shared/platform_utils.dart';
import 'package:venuebook/presentation/screens/shell/shell_drawer_scope.dart';

class WithdrawalsManagementScreen extends ConsumerWidget {
  const WithdrawalsManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(ownerWithdrawalsControllerProvider);
    final controller = ref.read(ownerWithdrawalsControllerProvider.notifier);
    final ownersState = ref.watch(accountOwnersControllerProvider);

    final hasActiveOwners = ownersState.owners.any((owner) => owner.isActive);

    final isMobile = PlatformUtils.isMobilePlatform();
    final drawerScope = ShellDrawerScope.maybeOf(context);
    final showDrawerButton = isMobile && drawerScope != null;

    return Scaffold(
      appBar: AppBar(
        leading: showDrawerButton
            ? IconButton(
                icon: const Icon(Icons.menu),
                tooltip: 'Open navigation',
                onPressed: drawerScope.openDrawer,
              )
            : null,
        title: const Text('Withdrawals Entry & History'),
        actions: [
          if (isMobile)
            IconButton(
              icon: const Icon(Icons.filter_list),
              tooltip: 'Filters',
              onPressed: () => _showFilterBottomSheet(context, state, controller, ownersState),
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: state.isLoading ? null : controller.refresh,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-withdrawals',
        onPressed: state.isSaving || !hasActiveOwners
            ? null
            : () => _showCreateDialog(context, controller, ownersState),
        icon: const Icon(Icons.add),
        label: const Text('Add Withdrawal'),
      ),
      body: Column(
        children: [
          if (state.errorMessage != null)
            _ErrorBanner(
              message: state.errorMessage!,
              onDismiss: controller.dismissError,
            ),
          if (!isMobile)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Column(
                children: [
                  WithdrawalsFilters(
                    state: state,
                    controller: controller,
                    ownersState: ownersState,
                  ),
                  const SizedBox(height: 8),
                  WithdrawalsTotalCard(withdrawals: state.withdrawals),
                ],
              ),
            ),
          Expanded(
            child: WithdrawalsHistoryView(
              withdrawals: state.withdrawals,
              isLoading: state.isLoading,
              ownerNameResolver: state.ownerNameFor,
              onEdit: (withdrawal) =>
                  _showEditDialog(context, controller, ownersState, withdrawal),
              onDelete: (withdrawal) =>
                  _confirmDelete(context, controller, withdrawal),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showCreateDialog(
    BuildContext context,
    OwnerWithdrawalsController controller,
    AccountOwnersState ownersState,
  ) async {
    final ownerMap = {
      for (final owner in ownersState.owners.where((o) => o.isActive))
        owner.id: owner.name,
    };
    if (ownerMap.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No active owners available for withdrawal.')),
      );
      return;
    }
    final result = await showOwnerWithdrawalFormDialog(
      context: context,
      ownerNames: ownerMap,
    );
    if (result != null) {
      final response = await controller.createWithdrawal(result);
      _showSnackBarForResult(
        context,
        response,
        successMessage: 'Withdrawal recorded.',
      );
    }
  }

  Future<void> _showEditDialog(
    BuildContext context,
    OwnerWithdrawalsController controller,
    AccountOwnersState ownersState,
    OwnerWithdrawal withdrawal,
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
    if (result != null) {
      final response = await controller.updateWithdrawal(withdrawal.id, result);
      _showSnackBarForResult(
        context,
        response,
        successMessage: 'Withdrawal updated.',
      );
    }
  }

  Future<void> _confirmDelete(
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
    if (confirm) {
      final response = await controller.deleteWithdrawal(withdrawal.id);
      _showSnackBarForResult(
        context,
        response,
        successMessage: 'Withdrawal deleted.',
      );
    }
  }

  Future<void> _showFilterBottomSheet(
    BuildContext context,
    OwnerWithdrawalsState state,
    OwnerWithdrawalsController controller,
    AccountOwnersState ownersState,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) {
            return SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Text(
                          'Filters',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: scrollController,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          WithdrawalsFilters(
                            state: state,
                            controller: controller,
                            ownersState: ownersState,
                          ),
                          const SizedBox(height: 16),
                          WithdrawalsTotalCard(withdrawals: state.withdrawals),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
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

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onDismiss});

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return MaterialBanner(
      backgroundColor: Theme.of(context).colorScheme.errorContainer,
      content: Text(
        message,
        style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
      ),
      actions: [TextButton(onPressed: onDismiss, child: const Text('DISMISS'))],
    );
  }
}

