import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/providers/account_owner_providers.dart';
import 'package:venuebook/application/providers/app_settings_providers.dart';
import 'package:venuebook/application/providers/attachment_providers.dart';
import 'package:venuebook/application/providers/dashboard_providers.dart';
import 'package:venuebook/application/providers/expense_providers.dart';
import 'package:venuebook/application/providers/location_providers.dart';
import 'package:venuebook/application/providers/missed_day_notification_providers.dart';
import 'package:venuebook/application/providers/sale_providers.dart';
import 'package:venuebook/application/services/missed_day_detection_service.dart';
import 'package:venuebook/application/providers/sales_category_providers.dart';
import 'package:venuebook/infrastructure/storage/attachment_file_storage.dart';
import 'package:venuebook/domain/entities/account_owner.dart';
import 'package:venuebook/domain/entities/expense.dart';
import 'package:venuebook/domain/entities/expense_type.dart';
import 'package:venuebook/domain/entities/location.dart';
import 'package:venuebook/domain/entities/missed_day_notification.dart';
import 'package:venuebook/domain/entities/owner_withdrawal.dart';
import 'package:venuebook/domain/entities/ownership_share.dart';
import 'package:venuebook/domain/entities/sale.dart';
import 'package:venuebook/domain/repositories/app_settings_repository.dart';
import 'package:venuebook/presentation/screens/dashboard/dashboard_controller.dart';
import 'package:venuebook/presentation/screens/dashboard/dashboard_screen.dart';

import '../../../support/fake_dashboard_report_repository.dart';
import '../../../support/in_memory_account_owner_repository.dart';
import '../../../support/in_memory_attachment_repository.dart';
import '../../../support/in_memory_expense_repository.dart';
import '../../../support/in_memory_expense_type_repository.dart';
import '../../../support/in_memory_location_repository.dart';
import '../../../support/in_memory_missed_day_notification_repository.dart';
import '../../../support/in_memory_owner_withdrawal_repository.dart';
import '../../../support/in_memory_sale_repository.dart';
import '../../../support/in_memory_sales_category_repository.dart';

void main() {
  testWidgets('DashboardScreen renders summary cards and transactions', (
    tester,
  ) async {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.window.physicalSizeTestValue = const Size(1600, 1000);
    binding.window.devicePixelRatioTestValue = 1.0;
    addTearDown(() {
      binding.window.clearPhysicalSizeTestValue();
      binding.window.clearDevicePixelRatioTestValue();
    });

    final now = DateTime.now();
    final locationRepository = InMemoryLocationRepository();
    final saleRepository = InMemorySaleRepository();
    final expenseRepository = InMemoryExpenseRepository();
    final expenseTypeRepository = InMemoryExpenseTypeRepository([
      ExpenseType(
        id: 'salary',
        name: 'Salary',
        createdAt: DateTime.utc(2025, 1, 1),
        updatedAt: DateTime.utc(2025, 1, 1),
      ),
    ]);
    final withdrawalRepository = InMemoryOwnerWithdrawalRepository();
    final accountOwnerRepository = InMemoryAccountOwnerRepository();
    final missedNotificationRepository =
        InMemoryMissedDayNotificationRepository();
    final fixedNow = DateTime.utc(2025, 11, 24);
    var idCounter = 0;
    await missedNotificationRepository.seed(
      MissedDayNotification(
        id: 'missed-1',
        missedDate: fixedNow.subtract(const Duration(days: 1)),
        missingSales: true,
        missingExpenses: true,
        createdAt: fixedNow,
      ),
    );

    await locationRepository.seed(_location(id: 'loc-1', name: 'Main Cafe'));

    await saleRepository.seed(
      _sale(
        id: 'sale-1',
        amount: 5000,
        date: now.subtract(const Duration(days: 1)),
      ),
    );

    await expenseRepository.seed(
      _expense(
        id: 'expense-1',
        amount: 1500,
        typeId: 'salary',
        date: now.subtract(const Duration(days: 1)),
      ),
    );

    await withdrawalRepository.seed(
      _withdrawal(
        id: 'wd-1',
        amount: 500,
        date: now.subtract(const Duration(days: 1)),
      ),
    );

    await accountOwnerRepository.seed(
      AccountOwner(
        id: 'owner-1',
        name: 'Owner',
        createdAt: now,
        updatedAt: now,
      ),
    );

    final appSettings = _FakeAppSettingsRepository();

    final salesCategoryRepository = InMemorySalesCategoryRepository();
    final attachmentRepository = InMemoryAttachmentRepository();
    final attachmentStorage = AttachmentFileStorage();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appSettingsRepositoryProvider.overrideWithValue(appSettings),
          locationRepositoryProvider.overrideWithValue(locationRepository),
          saleRepositoryProvider.overrideWithValue(saleRepository),
          expenseRepositoryProvider.overrideWithValue(expenseRepository),
          expenseTypeRepositoryProvider.overrideWithValue(
            expenseTypeRepository,
          ),
          ownerWithdrawalRepositoryProvider.overrideWithValue(
            withdrawalRepository,
          ),
          accountOwnerRepositoryProvider.overrideWithValue(
            accountOwnerRepository,
          ),
          salesCategoryRepositoryProvider.overrideWithValue(
            salesCategoryRepository,
          ),
          missedDayNotificationRepositoryProvider.overrideWithValue(
            missedNotificationRepository,
          ),
          missedDayDetectionServiceProvider.overrideWithValue(
            MissedDayDetectionService(
              saleRepository: saleRepository,
              expenseRepository: expenseRepository,
              notificationRepository: missedNotificationRepository,
              nowProvider: () => fixedNow,
              idGenerator: () => 'missed-${idCounter++}',
            ),
          ),
          attachmentRepositoryProvider.overrideWithValue(attachmentRepository),
          attachmentStorageProvider.overrideWithValue(attachmentStorage),
          dashboardReportRepositoryProvider.overrideWithValue(
            FakeDashboardReportRepository(
              saleRepository: saleRepository,
              expenseRepository: expenseRepository,
              locationRepository: locationRepository,
              salesCategoryRepository: salesCategoryRepository,
            ),
          ),
        ],
        child: const MaterialApp(home: DashboardScreen()),
      ),
    );

    await tester.pump();
    await tester.pumpAndSettle();

    // Wait for dashboard to finish loading
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DashboardScreen)),
    );
    await container.read(dashboardControllerProvider.notifier).ensureLoaded();
    await tester.pumpAndSettle();

    // Check for errors first
    final errorMessage = container
        .read(dashboardControllerProvider)
        .errorMessage;
    if (errorMessage != null) {
      fail('Dashboard has error: $errorMessage');
    }

    // Check if dashboard is still loading
    final isLoading = container.read(dashboardControllerProvider).isLoading;
    if (isLoading) {
      // Wait for loading to complete
      await tester.pumpAndSettle(const Duration(seconds: 5));
    }

    expect(find.text('Dashboard'), findsWidgets);

    // Check for quick action buttons first (they're at the top)
    expect(find.text('Add Sale'), findsOneWidget);
    expect(find.text('Add Expense'), findsOneWidget);
    expect(find.text('Add Withdrawal'), findsOneWidget);

    // Verify summary data is loaded correctly
    final dashboardSummary = container
        .read(dashboardControllerProvider)
        .summary;
    expect(dashboardSummary.totalSales, closeTo(5000, 0.001));
    expect(dashboardSummary.totalExpenses, closeTo(1500, 0.001));
    expect(dashboardSummary.totalWithdrawals, closeTo(500, 0.001));

    // The summary grid should be rendered - verify by checking for Card widgets
    // The GridView might not be laid out properly in test environment,
    // but the cards should still exist in the widget tree
    expect(find.byType(Card), findsWidgets);

    // Try to find "Total Sales" text - it might need scrolling
    await tester.drag(
      find.byKey(const Key('dashboard_overview_list')),
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();
    expect(find.text('Total Sales'), findsWidgets);
    await tester.drag(
      find.byKey(const Key('dashboard_overview_list')),
      const Offset(0, -300),
    );
    expect(find.text('Analytics'), findsOneWidget);
    expect(find.text('Sales vs Expenses'), findsOneWidget);

    expect(container.read(dashboardControllerProvider).errorMessage, isNull);
    await container.read(dashboardControllerProvider.notifier).refresh();
    await tester.pumpAndSettle();
    final refreshedSummary = container
        .read(dashboardControllerProvider)
        .summary;
    expect(refreshedSummary.totalSales, closeTo(5000, 0.001));
    expect(refreshedSummary.totalExpenses, closeTo(1500, 0.001));
    expect(refreshedSummary.totalWithdrawals, closeTo(500, 0.001));
  });
}

Location _location({required String id, required String name}) {
  final now = DateTime.now();
  return Location(
    id: id,
    name: name,
    description: null,
    createdAt: now,
    updatedAt: now,
    ownershipShares: [
      OwnershipShare(
        id: '$id-share',
        locationId: id,
        ownerName: 'Owner',
        sharePercentage: 100,
        createdAt: now,
        updatedAt: now,
        accountOwnerId: 'owner-1',
      ),
    ],
  );
}

Sale _sale({
  required String id,
  required double amount,
  required DateTime date,
}) {
  final timestamp = DateTime.now();
  return Sale(
    id: id,
    locationId: 'loc-1',
    amount: amount,
    categoryId: null,
    notes: 'Busy day',
    transactionDate: date,
    createdAt: timestamp,
    updatedAt: timestamp,
  );
}

Expense _expense({
  required String id,
  required double amount,
  required String typeId,
  required DateTime date,
}) {
  final timestamp = DateTime.now();
  return Expense(
    id: id,
    locationId: 'loc-1',
    expenseTypeId: typeId,
    amount: amount,
    description: 'Payroll',
    transactionDate: date,
    createdAt: timestamp,
    updatedAt: timestamp,
  );
}

OwnerWithdrawal _withdrawal({
  required String id,
  required double amount,
  required DateTime date,
}) {
  final timestamp = DateTime.now();
  return OwnerWithdrawal(
    id: id,
    accountOwnerId: 'owner-1',
    amount: amount,
    purpose: 'Personal',
    withdrawalDate: date,
    createdAt: timestamp,
    updatedAt: timestamp,
  );
}

class _FakeAppSettingsRepository implements AppSettingsRepository {
  final Map<String, String> _store = {};

  @override
  Future<String?> read(String key) async => _store[key];

  @override
  Future<void> upsert(String key, String value) async {
    if (value.isEmpty) {
      _store.remove(key);
    } else {
      _store[key] = value;
    }
  }
}
