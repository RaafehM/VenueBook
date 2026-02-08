/// Domain representation of a sale entry captured per location/day.
///
/// References:
/// - `docs/hub/development/phase-1-mvp.md` (Sales Entry and History)
/// - `docs/hub/overview/tech_specs.md#53-sales-entry`
class Sale {
  Sale({
    required this.id,
    required String locationId,
    required double amount,
    String? categoryId,
    String? notes,
    required DateTime transactionDate,
    required this.createdAt,
    required this.updatedAt,
  }) : locationId = locationId.trim(),
       amount = amount,
       categoryId = categoryId?.trim(),
       notes = notes?.trim(),
       transactionDate = transactionDate.toUtc() {
    _validateId(id);
    _validateLocationId(this.locationId);
    _validateAmount(amount);
    _validateNotes(this.notes);
    _validateTransactionDate(this.transactionDate);
  }

  final String id;
  final String locationId;
  final double amount;
  final String? categoryId;
  final String? notes;
  final DateTime transactionDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  static const int maxNotesLength = 500;

  Sale copyWith({
    String? locationId,
    double? amount,
    String? categoryId,
    String? notes,
    DateTime? transactionDate,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Sale(
      id: id,
      locationId: locationId ?? this.locationId,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      notes: notes ?? this.notes,
      transactionDate: transactionDate ?? this.transactionDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static void _validateId(String value) {
    if (value.trim().isEmpty) {
      throw ArgumentError('Sale.id cannot be empty');
    }
  }

  static void _validateLocationId(String value) {
    if (value.isEmpty) {
      throw ArgumentError('Sale.locationId cannot be empty');
    }
  }

  static void _validateAmount(double value) {
    if (!value.isFinite) {
      throw ArgumentError('Sale.amount must be a finite number');
    }
    if (value <= 0) {
      throw ArgumentError('Sale.amount must be greater than zero');
    }
  }

  static void _validateNotes(String? value) {
    if (value == null || value.isEmpty) {
      return;
    }
    if (value.length > maxNotesLength) {
      throw ArgumentError(
        'Sale.notes cannot exceed $maxNotesLength characters',
      );
    }
  }

  static void _validateTransactionDate(DateTime value) {
    final today = DateTime.now().toUtc();
    if (value.isAfter(today)) {
      throw ArgumentError('Transaction date cannot be in the future');
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Sale && runtimeType == other.runtimeType && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
