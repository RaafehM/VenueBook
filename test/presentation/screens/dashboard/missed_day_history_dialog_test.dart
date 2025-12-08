import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/controllers/missed_day_notification_history_controller.dart';
import 'package:venuebook/application/providers/missed_day_notification_providers.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/services/missed_day_detection_service.dart';
import 'package:venuebook/domain/entities/aggregation_result.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/entities/missed_day_notification.dart';
import 'package:venuebook/domain/entities/sale.dart';
import 'package:venuebook/domain/repositories/expense_repository.dart';
import 'package:venuebook/domain/repositories/missed_day_notification_repository.dart';
import 'package:venuebook/domain/repositories/sale_repository.dart';
import 'package:venuebook/presentation/screens/dashboard/widgets/missed_day_history_dialog.dart';

void main() {
  testWidgets('history dialog renders entries and restores them', (
    tester,
  ) async {
    final controller = _FakeHistoryController();
    var refreshed = false;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          missedDayNotificationHistoryControllerProvider.overrideWith(
            (ref) => controller,
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: Consumer(
                builder: (context, ref, _) {
                  return FilledButton(
                    onPressed: () =>
                        showMissedDayHistoryDialog(context, ref, () async {
                          refreshed = true;
                        }),
                    child: const Text('Open history'),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open history'));
    await tester.pumpAndSettle();

    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Sales missing'), findsOneWidget);

    await tester.tap(find.text('Re-enable'));
    await tester.pumpAndSettle();

    expect(refreshed, isTrue);
    expect(controller.restoredIds, contains('history'));
    expect(find.byType(SnackBar), findsOneWidget);
  });
}

class _FakeHistoryController extends MissedDayNotificationHistoryController {
  _FakeHistoryController()
    : restoredIds = <String>[],
      super(
        repository: _NotificationRepositoryStub(),
        detectionService: _DetectionServiceStub(),
        initialRange: DateTimeRange(
          start: DateTime.utc(2023, 1, 1),
          end: DateTime.utc(2023, 1, 7),
        ),
      ) {
    state = MissedDayNotificationHistoryState(
      range: state.range,
      notifications: [
        MissedDayNotification(
          id: 'history',
          missedDate: DateTime.utc(2023, 1, 5),
          missingSales: true,
          missingExpenses: false,
          createdAt: DateTime.utc(2023, 1, 6),
          isDismissed: true,
          dismissedAt: DateTime.utc(2023, 1, 7),
        ),
      ],
      isLoading: false,
    );
  }

  final List<String> restoredIds;

  @override
  Future<void> load() async {
    state = state.copyWith(isLoading: false);
  }

  @override
  Future<UseCaseResult<void>> restoreNotification(String id) async {
    restoredIds.add(id);
    state = state.copyWith(
      notifications: state.notifications
          .map(
            (notification) => notification.id == id
                ? notification.copyWith(isDismissed: false)
                : notification,
          )
          .toList(),
    );
    return UseCaseResult.success(null);
  }
}

class _DetectionServiceStub extends MissedDayDetectionService {
  _DetectionServiceStub()
    : super(
        saleRepository: _SaleRepositoryStub(),
        expenseRepository: _ExpenseRepositoryStub(),
        notificationRepository: _NotificationRepositoryStub(),
      );
}

class _NotificationRepositoryStub implements MissedDayNotificationRepository {
  @override
  Future<void> deleteByDate(DateTime missedDate) {
    throw UnimplementedError();
  }

  @override
  Future<void> dismiss(String id) {
    throw UnimplementedError();
  }

  @override
  Future<void> dismissAll() {
    throw UnimplementedError();
  }

  @override
  Future<List<MissedDayNotification>> fetchActive() {
    throw UnimplementedError();
  }

  @override
  Future<List<MissedDayNotification>> fetchAll() {
    throw UnimplementedError();
  }

  @override
  Future<List<MissedDayNotification>> fetchHistory({
    required DateTime start,
    required DateTime end,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<MissedDayNotification?> findByDate(DateTime missedDate) {
    throw UnimplementedError();
  }

  @override
  Future<void> restore(String id) {
    throw UnimplementedError();
  }

  @override
  Future<void> upsert(MissedDayNotification notification) {
    throw UnimplementedError();
  }
}

class _SaleRepositoryStub implements SaleRepository {
  @override
  Future<Sale> create(Sale sale) => throw UnimplementedError();

  @override
  Future<void> delete(String id) => throw UnimplementedError();

  @override
  Future<List<Sale>> fetchByDateRange({
    required DateTime start,
    required DateTime end,
    String? locationId,
    String? categoryId,
    int? limit,
    int? offset,
  }) async => [];

  @override
  Future<List<Sale>> fetchByLocation(
    String locationId, {
    DateTime? start,
    DateTime? end,
  }) => throw UnimplementedError();

  @override
  Future<List<Sale>> fetchRecent({int limit = 20}) =>
      throw UnimplementedError();

  @override
  Future<Sale?> findById(String id) => throw UnimplementedError();

  @override
  Future<Sale> update(Sale sale) => throw UnimplementedError();

  @override
  Future<double> sumByDateRange({
    required DateTime start,
    required DateTime end,
    String? locationId,
  }) => throw UnimplementedError();

  @override
  Future<List<DailyTotal>> getDailySalesTotals({
    required DateTime start,
    required DateTime end,
  }) => throw UnimplementedError();

  @override
  Future<List<LocationTotal>> getLocationSalesTotals({
    required DateTime start,
    required DateTime end,
  }) => throw UnimplementedError();
}

class _ExpenseRepositoryStub implements ExpenseRepository {
  @override
  Future<Expense> create(Expense expense) => throw UnimplementedError();

  @override
  Future<void> delete(String id) => throw UnimplementedError();

  @override
  Future<List<Expense>> fetchByDateRange({
    required DateTime start,
    required DateTime end,
    String? locationId,
    String? expenseTypeId,
    int? limit,
    int? offset,
  }) async => [];

  @override
  Future<List<Expense>> fetchByLocation(
    String locationId, {
    DateTime? start,
    DateTime? end,
  }) => throw UnimplementedError();

  @override
  Future<List<Expense>> fetchByType(
    String expenseTypeId, {
    DateTime? start,
    DateTime? end,
  }) => throw UnimplementedError();

  @override
  Future<List<Expense>> fetchRecent({int limit = 20}) =>
      throw UnimplementedError();

  @override
  Future<Expense?> findById(String id) => throw UnimplementedError();

  @override
  Future<Expense> update(Expense expense) => throw UnimplementedError();

  @override
  Future<double> sumByDateRange({
    required DateTime start,
    required DateTime end,
    String? locationId,
    String? expenseTypeId,
  }) => throw UnimplementedError();

  @override
  Future<List<DailyTotal>> getDailyExpenseTotals({
    required DateTime start,
    required DateTime end,
  }) => throw UnimplementedError();

  @override
  Future<List<LocationTotal>> getLocationExpenseTotals({
    required DateTime start,
    required DateTime end,
  }) => throw UnimplementedError();
}
