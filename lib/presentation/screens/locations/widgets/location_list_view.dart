import 'package:flutter/material.dart';
import 'package:venuebook/domain/entities/location.dart';

class LocationListView extends StatelessWidget {
  const LocationListView({
    super.key,
    required this.locations,
    required this.isLoading,
    required this.selectedLocationId,
    required this.onSelect,
    required this.onCreateRequest,
  });

  final List<Location> locations;
  final bool isLoading;
  final String? selectedLocationId;
  final ValueChanged<String> onSelect;
  final VoidCallback onCreateRequest;

  @override
  Widget build(BuildContext context) {
    if (isLoading && locations.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (locations.isEmpty) {
      return _EmptyState(onCreateRequest: onCreateRequest);
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: locations.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final location = locations[index];
        final selected = selectedLocationId == location.id;
        return Card(
          color: selected
              ? Theme.of(context).colorScheme.primaryContainer
              : null,
          child: ListTile(
            onTap: () => onSelect(location.id),
            title: Text(
              location.name,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: selected
                    ? Theme.of(context).colorScheme.onPrimaryContainer
                    : null,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (location.description != null &&
                    location.description!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      location.description!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    _InfoChip(
                      icon: Icons.people_outline,
                      label: '${location.ownershipShares.length} owner(s)',
                    ),
                    _InfoChip(
                      icon: Icons.percent,
                      label:
                          'Total ${location.totalOwnershipPercentage.toStringAsFixed(0)}%',
                    ),
                    _InfoChip(
                      icon: location.isActive
                          ? Icons.check_circle_outline
                          : Icons.archive_outlined,
                      label: location.isActive ? 'Active' : 'Archived',
                    ),
                  ],
                ),
              ],
            ),
            selected: selected,
          ),
        );
      },
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onCreateRequest});

  final VoidCallback onCreateRequest;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.storefront, size: 48, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              'No locations yet',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Add your first venue to start tracking sales, expenses, '
              'and ownership shares.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onCreateRequest,
              icon: const Icon(Icons.add),
              label: const Text('Add Location'),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Chip(avatar: Icon(icon, size: 16), label: Text(label));
  }
}
