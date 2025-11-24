import 'package:flutter/material.dart';
import 'package:venuebook/domain/entities/account_owner.dart';

typedef AccountOwnerCallback = void Function(AccountOwner owner);

class AccountOwnerListView extends StatelessWidget {
  const AccountOwnerListView({
    super.key,
    required this.owners,
    required this.isLoading,
    required this.selectedOwnerId,
    required this.onSelect,
    required this.onCreateRequest,
    required this.onEdit,
    required this.onArchive,
    this.totalsByOwner = const {},
  });

  final List<AccountOwner> owners;
  final bool isLoading;
  final String? selectedOwnerId;
  final ValueChanged<String> onSelect;
  final VoidCallback onCreateRequest;
  final AccountOwnerCallback onEdit;
  final AccountOwnerCallback onArchive;
  final Map<String, double> totalsByOwner;

  @override
  Widget build(BuildContext context) {
    if (isLoading && owners.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (owners.isEmpty) {
      return _EmptyOwnersState(onCreateRequest: onCreateRequest);
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Text(
                'Account Owners',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: onCreateRequest,
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('Add Owner'),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: owners.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final owner = owners[index];
              final isSelected = owner.id == selectedOwnerId;
              final total = totalsByOwner[owner.id] ?? 0;
              return Card(
                color: isSelected
                    ? Theme.of(context).colorScheme.secondaryContainer
                    : null,
                child: ListTile(
                  onTap: () => onSelect(owner.id),
                  title: Text(owner.name),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        owner.isActive ? 'Active' : 'Archived',
                        style: TextStyle(
                          color: owner.isActive
                              ? Colors.green.shade700
                              : Colors.grey,
                        ),
                      ),
                      Text(
                        '${total.toStringAsFixed(2)} AED withdrawn',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  trailing: Wrap(
                    spacing: 4,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        tooltip: 'Edit owner',
                        onPressed: () => onEdit(owner),
                      ),
                      IconButton(
                        icon: const Icon(Icons.archive_outlined),
                        tooltip: 'Archive owner',
                        onPressed: owner.isActive
                            ? () => onArchive(owner)
                            : null,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _EmptyOwnersState extends StatelessWidget {
  const _EmptyOwnersState({required this.onCreateRequest});

  final VoidCallback onCreateRequest;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.people_outline, size: 48, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              'No account owners yet',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Add your first owner to start tracking withdrawals.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onCreateRequest,
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('Add Owner'),
            ),
          ],
        ),
      ),
    );
  }
}
