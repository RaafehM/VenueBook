import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/domain/entities/account_owner.dart';

void main() {
  group('AccountOwner', () {
    final now = DateTime.utc(2025, 11, 24);

    AccountOwner buildOwner({String name = 'Owner One'}) {
      return AccountOwner(
        id: 'owner-1',
        name: name,
        createdAt: now,
        updatedAt: now,
      );
    }

    test('trims whitespace from name', () {
      final owner = buildOwner(name: '  Alice  ');
      expect(owner.name, 'Alice');
    });

    test('throws when name is empty or too long', () {
      expect(() => buildOwner(name: '   '), throwsArgumentError);
      final longName = 'x' * (AccountOwner.maxNameLength + 1);
      expect(() => buildOwner(name: longName), throwsArgumentError);
    });

    test('copyWith preserves identity', () {
      final owner = buildOwner();
      final updated = owner.copyWith(name: 'Updated', isActive: false);

      expect(updated.id, owner.id);
      expect(updated.name, 'Updated');
      expect(updated.isActive, isFalse);
    });
  });
}
