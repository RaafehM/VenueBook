import 'package:venuebook/domain/entities/aggregation_result.dart';
import 'package:venuebook/domain/entities/sale.dart';

/// Contract for persisting and querying sales.
abstract class SaleRepository {
  Future<Sale> create(Sale sale);

  Future<Sale> update(Sale sale);

  Future<void> delete(String id);

  Future<Sale?> findById(String id);

  Future<List<Sale>> fetchByDateRange({
    required DateTime start,
    required DateTime end,
    String? locationId,
    String? categoryId,
    int? limit,
    int? offset,
  });

  Future<List<Sale>> fetchByLocation(
    String locationId, {
    DateTime? start,
    DateTime? end,
  });

  Future<List<Sale>> fetchRecent({int limit = 20});

  /// Returns the aggregated sum of sales for the supplied filters.
  Future<double> sumByDateRange({
    required DateTime start,
    required DateTime end,
    String? locationId,
  });

  Future<List<DailyTotal>> getDailySalesTotals({
    required DateTime start,
    required DateTime end,
  });

  Future<List<LocationTotal>> getLocationSalesTotals({
    required DateTime start,
    required DateTime end,
  });
}
