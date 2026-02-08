import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';

void main() {
  group('Location', () {
    final now = DateTime.utc(2025, 11, 23);

    OwnershipShare buildShare({
      required String id,
      required double percentage,
      String owner = 'Owner',
      String locationId = 'loc-1',
      String accountOwnerId = 'owner-1',
    }) {
      return OwnershipShare(
        id: id,
        locationId: locationId,
        ownerName: owner,
        sharePercentage: percentage,
        createdAt: now,
        updatedAt: now,
        accountOwnerId: accountOwnerId,
      );
    }

    Location buildLocation({
      String id = 'loc-1',
      String name = 'Café Downtown',
      String? description = 'Main branch',
      List<OwnershipShare>? shares,
      bool isActive = true,
    }) {
      final resolvedShares =
          shares ??
          [
            buildShare(id: 'share-1', percentage: 60, owner: 'Owner A', accountOwnerId: 'owner-a'),
            buildShare(id: 'share-2', percentage: 40, owner: 'Owner B', accountOwnerId: 'owner-b'),
          ];

      return Location(
        id: id,
        name: name,
        description: description,
        createdAt: now,
        updatedAt: now,
        isActive: isActive,
        ownershipShares: resolvedShares,
      );
    }

    test('creates location when ownership shares total 100%', () {
      final location = buildLocation(
        name: '  Downtown  ',
        description: '  HQ  ',
      );

      expect(location.name, 'Downtown');
      expect(location.description, 'HQ');
      expect(location.totalOwnershipPercentage, closeTo(100, 0.0001));
      expect(location.isActive, isTrue);
      expect(
        () => location.ownershipShares.add(
          buildShare(id: 'share-99', percentage: 0),
        ),
        throwsUnsupportedError,
      );
    });

    test('throws when name is empty or exceeds limit', () {
      expect(() => buildLocation(name: '   '), throwsArgumentError);
      final longName = 'x' * (Location.maxNameLength + 1);
      expect(() => buildLocation(name: longName), throwsArgumentError);
    });

    test('throws when description exceeds limit', () {
      final longDescription = 'y' * (Location.maxDescriptionLength + 1);
      expect(
        () => buildLocation(description: longDescription),
        throwsArgumentError,
      );
    });

    test('throws when ownership shares list is empty', () {
      expect(() => buildLocation(shares: []), throwsArgumentError);
    });

    test('throws when ownership shares do not total 100%', () {
      expect(
        () => buildLocation(
          shares: [
            buildShare(id: 'share-1', percentage: 50),
            buildShare(id: 'share-2', percentage: 30),
          ],
        ),
        throwsArgumentError,
      );
    });

    test('throws when share belongs to a different location', () {
      expect(
        () => buildLocation(
          shares: [
            buildShare(id: 'share-1', percentage: 60),
            buildShare(id: 'share-2', percentage: 40, locationId: 'loc-2'),
          ],
        ),
        throwsArgumentError,
      );
    });

    test('copyWith updates provided fields and revalidates shares', () {
      final location = buildLocation();
      final updatedShareA = location.ownershipShares.first.copyWith(
        sharePercentage: 70,
        updatedAt: now.add(const Duration(hours: 1)),
      );
      final updatedShareB = location.ownershipShares.last.copyWith(
        sharePercentage: 30,
        updatedAt: now.add(const Duration(hours: 1)),
      );

      final updated = location.copyWith(
        name: 'New Name',
        description: 'Updated description',
        isActive: false,
        ownershipShares: [updatedShareA, updatedShareB],
        updatedAt: now.add(const Duration(days: 1)),
      );

      expect(updated.name, 'New Name');
      expect(updated.description, 'Updated description');
      expect(updated.isActive, isFalse);
      expect(updated.totalOwnershipPercentage, closeTo(100, 0.0001));
    });
  });
}
