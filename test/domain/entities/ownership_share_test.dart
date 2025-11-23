import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';

void main() {
  group('OwnershipShare', () {
    final now = DateTime.utc(2025, 11, 23);

    OwnershipShare buildShare({
      double sharePercentage = 60,
      String ownerName = 'Owner A',
    }) {
      return OwnershipShare(
        id: 'share-1',
        locationId: 'loc-1',
        ownerName: ownerName,
        sharePercentage: sharePercentage,
        createdAt: now,
        updatedAt: now,
      );
    }

    test('creates share with trimmed owner name', () {
      final share = buildShare(ownerName: '  Owner A  ');

      expect(share.ownerName, 'Owner A');
      expect(share.sharePercentage, 60);
    });

    test('throws when owner name is empty', () {
      expect(
        () => buildShare(ownerName: '   '),
        throwsArgumentError,
      );
    });

    test('throws when owner name exceeds max length', () {
      final longName = 'x' * (OwnershipShare.maxOwnerNameLength + 1);

      expect(
        () => buildShare(ownerName: longName),
        throwsArgumentError,
      );
    });

    test('throws when share percentage is outside 0-100', () {
      expect(
        () => buildShare(sharePercentage: -0.5),
        throwsArgumentError,
      );
      expect(
        () => buildShare(sharePercentage: 100.1),
        throwsArgumentError,
      );
    });

    test('throws when share percentage is not finite', () {
      expect(
        () => buildShare(sharePercentage: double.nan),
        throwsArgumentError,
      );
    });

    test('copyWith produces updated immutable share', () {
      final share = buildShare();
      final updated = share.copyWith(
        ownerName: 'Owner B',
        sharePercentage: 40,
        isActive: false,
        updatedAt: now.add(const Duration(days: 1)),
      );

      expect(updated.id, share.id);
      expect(updated.locationId, share.locationId);
      expect(updated.ownerName, 'Owner B');
      expect(updated.sharePercentage, 40);
      expect(updated.isActive, isFalse);
      expect(updated.updatedAt.isAfter(share.updatedAt), isTrue);
    });
  });
}

