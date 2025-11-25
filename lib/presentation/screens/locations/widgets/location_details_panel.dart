import 'package:characters/characters.dart';
import 'package:flutter/material.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';

class LocationDetailsPanel extends StatelessWidget {
  const LocationDetailsPanel({
    super.key,
    required this.location,
    required this.isProcessing,
    this.isCompact = false,
    this.onEdit,
    this.onArchive,
    this.onViewReport,
  });

  final Location? location;
  final bool isProcessing;
  final bool isCompact;
  final VoidCallback? onEdit;
  final VoidCallback? onArchive;
  final VoidCallback? onViewReport;

  @override
  Widget build(BuildContext context) {
    if (location == null) {
      return _EmptySelection(isCompact: isCompact);
    }

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  location!.name,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              _StatusChip(isActive: location!.isActive),
            ],
          ),
          if (location!.description != null &&
              location!.description!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                location!.description!,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          const SizedBox(height: 24),
          Text(
            'Ownership Shares',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Expanded(child: _SharesList(shares: location!.ownershipShares)),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              ElevatedButton.icon(
                onPressed: isProcessing ? null : onEdit,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit'),
              ),
              OutlinedButton.icon(
                onPressed: isProcessing || !(location?.isActive ?? false)
                    ? null
                    : onArchive,
                icon: const Icon(Icons.archive_outlined),
                label: const Text('Archive'),
              ),
              if (onViewReport != null)
                OutlinedButton.icon(
                  onPressed: isProcessing ? null : onViewReport,
                  icon: const Icon(Icons.insights_outlined),
                  label: const Text('View report'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptySelection extends StatelessWidget {
  const _EmptySelection({required this.isCompact});

  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: isCompact ? 16 : 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.store_rounded, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            Text(
              'Select a location to view details',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'You can create a new location or pick an existing one '
              'from the list.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = isActive ? colorScheme.primary : colorScheme.tertiary;
    return Chip(
      avatar: Icon(
        isActive ? Icons.check_circle_outline : Icons.archive_outlined,
        size: 16,
        color: color,
      ),
      label: Text(isActive ? 'Active' : 'Archived'),
      side: BorderSide(color: color),
    );
  }
}

class _SharesList extends StatelessWidget {
  const _SharesList({required this.shares});

  final List<OwnershipShare> shares;

  @override
  Widget build(BuildContext context) {
    if (shares.isEmpty) {
      return const Center(child: Text('No ownership shares defined.'));
    }

    return ListView.separated(
      itemCount: shares.length,
      separatorBuilder: (_, __) => const Divider(),
      itemBuilder: (context, index) {
        final share = shares[index];
        return ListTile(
          leading: CircleAvatar(
            child: Text(
              share.ownerName.isEmpty
                  ? '?'
                  : share.ownerName.characters.first.toUpperCase(),
            ),
          ),
          title: Text(share.ownerName),
          subtitle: Text('Share: ${share.sharePercentage.toStringAsFixed(1)}%'),
        );
      },
    );
  }
}
