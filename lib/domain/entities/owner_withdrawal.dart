/// Domain entity that captures a withdrawal made by any account owner.
///
/// Requirements reference:
/// - `docs/hub/overview/tech_specs.md#55-account-owner-management`
/// - `docs/hub/development/phase-1-mvp.md` (Withdrawals feature)
class OwnerWithdrawal {
  OwnerWithdrawal({
    required this.id,
    required String accountOwnerId,
    required double amount,
    required String purpose,
    required DateTime withdrawalDate,
    required this.createdAt,
    required this.updatedAt,
    this.deductByShares = false,
  }) : accountOwnerId = accountOwnerId.trim(),
       amount = _sanitizeAmount(amount),
       purpose = purpose.trim(),
       withdrawalDate = withdrawalDate.toUtc() {
    _validateId(id);
    _validateAccountOwnerId(this.accountOwnerId);
    _validatePurpose(this.purpose);
    _validateWithdrawalDate(this.withdrawalDate);
  }

  final String id;
  final String accountOwnerId;
  final double amount;
  final String purpose;
  final DateTime withdrawalDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool deductByShares;

  static const int maxPurposeLength = 500;

  OwnerWithdrawal copyWith({
    String? accountOwnerId,
    double? amount,
    String? purpose,
    DateTime? withdrawalDate,
    DateTime? updatedAt,
    bool? deductByShares,
  }) {
    return OwnerWithdrawal(
      id: id,
      accountOwnerId: accountOwnerId ?? this.accountOwnerId,
      amount: amount ?? this.amount,
      purpose: purpose ?? this.purpose,
      withdrawalDate: withdrawalDate ?? this.withdrawalDate,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deductByShares: deductByShares ?? this.deductByShares,
    );
  }

  static void _validateId(String value) {
    if (value.trim().isEmpty) {
      throw ArgumentError('OwnerWithdrawal.id cannot be empty');
    }
  }

  static void _validateAccountOwnerId(String value) {
    if (value.isEmpty) {
      throw ArgumentError('accountOwnerId is required.');
    }
  }

  static double _sanitizeAmount(double value) {
    if (!value.isFinite || value <= 0) {
      throw ArgumentError('Withdrawal amount must be greater than zero.');
    }
    return value;
  }

  static void _validatePurpose(String value) {
    if (value.isEmpty) {
      throw ArgumentError('Purpose is required.');
    }
    if (value.length > maxPurposeLength) {
      throw ArgumentError(
        'Purpose cannot exceed $maxPurposeLength characters.',
      );
    }
  }

  static void _validateWithdrawalDate(DateTime value) {
    final now = DateTime.now().toUtc();
    if (value.isAfter(now)) {
      throw ArgumentError('Withdrawal date cannot be in the future.');
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is OwnerWithdrawal && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
