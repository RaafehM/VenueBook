import 'package:venuebook/domain/entities/aggregation_result.dart';
import 'package:venuebook/domain/entities/sale.dart';
import 'package:venuebook/domain/repositories/sale_repository.dart';

class InMemorySaleRepository implements SaleRepository {
  final _sales = <String, Sale>{};

  Future<void> seed(Sale sale) async {
    _sales[sale.id] = sale;
  }

  @override
  Future<Sale> create(Sale sale) async {
    _sales[sale.id] = sale;
    return sale;
  }

  @override
  Future<Sale> update(Sale sale) async {
    if (!_sales.containsKey(sale.id)) {
      throw StateError('Sale not found');
    }
    _sales[sale.id] = sale;
    return sale;
  }

  @override
  Future<void> delete(String id) async {
    _sales.remove(id);
  }

  @override
  Future<Sale?> findById(String id) async {
    return _sales[id];
  }

  @override
  Future<List<Sale>> fetchByDateRange({
    required DateTime start,
    required DateTime end,
    String? locationId,
    String? categoryId,
    int? limit,
    int? offset,
  }) async {
    final filtered =
        _sales.values
            .where(
              (sale) =>
                  !sale.transactionDate.isBefore(start) &&
                  !sale.transactionDate.isAfter(end) &&
                  (locationId == null || sale.locationId == locationId) &&
                  (categoryId == null || sale.categoryId == categoryId),
            )
            .toList()
          ..sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    final effectiveOffset = offset ?? 0;
    final effectiveLimit = limit ?? filtered.length;
    return filtered
        .skip(effectiveOffset)
        .take(effectiveLimit)
        .toList(growable: false);
  }

  @override
  Future<List<Sale>> fetchByLocation(
    String locationId, {
    DateTime? start,
    DateTime? end,
  }) async {
    return _sales.values
        .where(
          (sale) =>
              sale.locationId == locationId &&
              (start == null || !sale.transactionDate.isBefore(start)) &&
              (end == null || !sale.transactionDate.isAfter(end)),
        )
        .toList()
      ..sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
  }

  @override
  Future<List<Sale>> fetchRecent({int limit = 20}) async {
    final sorted = _sales.values.toList()
      ..sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    return sorted.take(limit).toList();
  }

  @override
  Future<double> sumByDateRange({
    required DateTime start,
    required DateTime end,
    String? locationId,
  }) async {
    return _sales.values
        .where(
          (sale) =>
              !sale.transactionDate.isBefore(start) &&
              !sale.transactionDate.isAfter(end) &&
              (locationId == null || sale.locationId == locationId),
        )
        .fold<double>(0, (total, sale) => total + sale.amount);
  }
  @override
  Future<List<DailyTotal>> getDailySalesTotals({
    required DateTime start,
    required DateTime end,
  }) async {
    final filtered = _sales.values.where(
      (sale) =>
          !sale.transactionDate.isBefore(start) &&
          !sale.transactionDate.isAfter(end),
    );
    final map = <DateTime, double>{};
    for (final sale in filtered) {
      final local = sale.transactionDate.toLocal();
      final day = DateTime(local.year, local.month, local.day);
      map[day] = (map[day] ?? 0) + sale.amount;
    }
    return map.entries
        .map((e) => DailyTotal(date: e.key, amount: e.value))
        .toList();
  }

  @override
  Future<List<LocationTotal>> getLocationSalesTotals({
    required DateTime start,
    required DateTime end,
  }) async {
    final filtered = _sales.values.where(
      (sale) =>
          !sale.transactionDate.isBefore(start) &&
          !sale.transactionDate.isAfter(end),
    );
    final map = <String, double>{};
    for (final sale in filtered) {
      map[sale.locationId] = (map[sale.locationId] ?? 0) + sale.amount;
    }
    return map.entries
        .map((e) => LocationTotal(locationId: e.key, amount: e.value))
        .toList();
  }
}
