/// Domain representation of an expense entry tied to a specific location and
/// expense type.
///
/// References:
/// - `docs/hub/overview/tech_specs.md#54-expense-entry`
/// - `docs/hub/development/phase-1-mvp.md` (Expense Entry and History)
class Expense {
  Expense({
    required this.id,
    required String locationId,
    required String expenseTypeId,
    required double amount,
    required String description,
    required DateTime transactionDate,
    required this.createdAt,
    required this.updatedAt,
  }) : locationId = locationId.trim(),
       expenseTypeId = expenseTypeId.trim(),
       amount = amount,
       description = description.trim(),
       transactionDate = transactionDate.toUtc() {
    _validateId(id);
    _validateLocationId(this.locationId);
    _validateExpenseTypeId(this.expenseTypeId);
    _validateAmount(amount);
    _validateDescription(this.description);
    _validateTransactionDate(this.transactionDate);
  }

  final String id;
  final String locationId;
  final String expenseTypeId;
  final double amount;
  final String description;
  final DateTime transactionDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  static const int maxDescriptionLength = 500;

  Expense copyWith({
    String? locationId,
    String? expenseTypeId,
    double? amount,
    String? description,
    DateTime? transactionDate,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Expense(
      id: id,
      locationId: locationId ?? this.locationId,
      expenseTypeId: expenseTypeId ?? this.expenseTypeId,
      amount: amount ?? this.amount,
      description: description ?? this.description,
      transactionDate: transactionDate ?? this.transactionDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static void _validateId(String value) {
    if (value.trim().isEmpty) {
      throw ArgumentError('Expense.id cannot be empty');
    }
  }

  static void _validateLocationId(String value) {
    if (value.isEmpty) {
      throw ArgumentError('Expense.locationId cannot be empty');
    }
  }

  static void _validateExpenseTypeId(String value) {
    if (value.isEmpty) {
      throw ArgumentError('Expense.expenseTypeId cannot be empty');
    }
  }

  static void _validateAmount(double value) {
    if (!value.isFinite) {
      throw ArgumentError('Expense.amount must be a finite number');
    }
    if (value <= 0) {
      throw ArgumentError('Expense.amount must be greater than zero');
    }
  }

  static void _validateDescription(String value) {
    if (value.isEmpty) {
      throw ArgumentError('Expense.description is required');
    }
    if (value.length > maxDescriptionLength) {
      throw ArgumentError(
        'Expense.description cannot exceed $maxDescriptionLength characters',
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
      other is Expense && runtimeType == other.runtimeType && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
