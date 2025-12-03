import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/use_cases/account_owner/account_owner_use_cases.dart';
import 'package:venuebook/domain/entities/account_owner.dart';
import 'package:venuebook/presentation/screens/account_owners/account_owner_controller.dart';
import 'package:venuebook/presentation/screens/account_owners/widgets/account_owner_form_dialog.dart';
import 'package:venuebook/presentation/screens/account_owners/widgets/account_owner_list_view.dart';
import 'package:venuebook/presentation/screens/account_owners/owner_details_screen.dart';
import 'package:venuebook/presentation/shared/platform_utils.dart';
import 'package:venuebook/presentation/screens/shell/shell_drawer_scope.dart';

class AccountOwnerManagementScreen extends ConsumerWidget {
  const AccountOwnerManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ownersState = ref.watch(accountOwnersControllerProvider);
    final ownersController = ref.read(accountOwnersControllerProvider.notifier);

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
        title: const Text('Account Owners'),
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
      body: Column(
        children: [
          if (ownersState.errorMessage != null)
            _ErrorBanner(
              message: ownersState.errorMessage!,
              onDismissed: ownersController.dismissError,
            ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isMobile = PlatformUtils.isMobilePlatform();

                // Mobile: Navigation-based (list only, navigate to details)
                if (isMobile) {
                  return AccountOwnerListView(
                    owners: ownersState.owners,
                    isLoading: ownersState.isLoading,
                    selectedOwnerId: ownersState.selectedOwnerId,
                    totalsByOwner: const {},
                    onSelect: (ownerId) {
                      ownersController.selectOwner(ownerId);
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => OwnerDetailsScreen(ownerId: ownerId),
                        ),
                      );
                    },
                    onCreateRequest: () => _handleCreateOwner(
                      context,
                      ownersController,
                    ),
                    onEdit: (owner) => _handleEditOwner(
                      context,
                      ownersController,
                      owner,
                    ),
                    onArchive: (owner) => _handleArchiveOwner(
                      context,
                      ownersController,
                      owner,
                    ),
                  );
                }

                // Desktop: List view only
                return AccountOwnerListView(
                  owners: ownersState.owners,
                  isLoading: ownersState.isLoading,
                  selectedOwnerId: ownersState.selectedOwnerId,
                  totalsByOwner: const {},
                  onSelect: ownersController.selectOwner,
                  onCreateRequest: () => _handleCreateOwner(
                    context,
                    ownersController,
                  ),
                  onEdit: (owner) => _handleEditOwner(
                    context,
                    ownersController,
                    owner,
                  ),
                  onArchive: (owner) => _handleArchiveOwner(
                    context,
                    ownersController,
                    owner,
                  ),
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
  }

  Future<void> _handleEditOwner(
    BuildContext context,
    AccountOwnersController controller,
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
  }

  Future<void> _handleArchiveOwner(
    BuildContext context,
    AccountOwnersController controller,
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
