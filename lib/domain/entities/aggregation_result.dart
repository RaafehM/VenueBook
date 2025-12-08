class DailyTotal {
  final DateTime date;
  final double amount;

  DailyTotal({required this.date, required this.amount});
}

class LocationTotal {
  final String locationId;
  final double amount;

  LocationTotal({required this.locationId, required this.amount});
}
