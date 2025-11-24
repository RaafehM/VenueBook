import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/domain/entities/sale.dart';

void main() {
  group('Sale', () {
    final now = DateTime.utc(2025, 11, 24);

    Sale buildSale({
      double amount = 1200,
      DateTime? transactionDate,
      String locationId = 'loc-1',
      String? notes = 'Daily closing',
    }) {
      return Sale(
        id: 'sale-1',
        locationId: locationId,
        amount: amount,
        categoryId: 'cat-1',
        notes: notes,
        transactionDate: transactionDate ?? now,
        createdAt: now,
        updatedAt: now,
      );
    }

    test('trims text-based fields', () {
      final sale = buildSale(locationId: '  loc-1  ', notes: '  Busy day  ');

      expect(sale.locationId, 'loc-1');
      expect(sale.notes, 'Busy day');
    });

    test('throws when amount is non-positive or non-finite', () {
      expect(() => buildSale(amount: -5), throwsArgumentError);
      expect(() => buildSale(amount: 0), throwsArgumentError);
      expect(() => buildSale(amount: double.nan), throwsArgumentError);
    });

    test('throws when notes exceed max length', () {
      final longNotes = 'x' * (Sale.maxNotesLength + 1);
      expect(() => buildSale(notes: longNotes), throwsArgumentError);
    });

    test('throws when transaction date is in the future', () {
      final futureDate = DateTime.now().toUtc().add(const Duration(days: 1));
      expect(() => buildSale(transactionDate: futureDate), throwsArgumentError);
    });

    test('copyWith updates selected properties', () {
      final sale = buildSale();
      final updated = sale.copyWith(amount: 2300, notes: 'Updated notes');

      expect(updated.amount, 2300);
      expect(updated.notes, 'Updated notes');
      expect(updated.id, sale.id);
    });
  });
}
