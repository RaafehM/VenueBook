import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/app/venue_book_app.dart';
import 'package:venuebook/application/providers/account_owner_providers.dart';
import 'package:venuebook/application/providers/attachment_providers.dart';
import 'package:venuebook/application/providers/backup_providers.dart';
import 'package:venuebook/application/providers/dashboard_providers.dart';
import 'package:venuebook/application/providers/expense_providers.dart';
import 'package:venuebook/application/providers/location_providers.dart';
import 'package:venuebook/application/providers/missed_day_notification_providers.dart';
import 'package:venuebook/application/providers/sales_category_providers.dart';
import 'package:venuebook/application/providers/sale_providers.dart';
import 'package:venuebook/application/providers/app_settings_providers.dart';
import 'package:venuebook/application/services/missed_day_detection_service.dart';
import 'package:venuebook/application/services/backup_service.dart';
import 'package:venuebook/infrastructure/storage/attachment_file_storage.dart';
import 'package:venuebook/domain/entities/expense_type.dart';
import 'package:venuebook/domain/entities/backup_record.dart';
import 'package:venuebook/domain/repositories/backup_repository.dart';
import 'package:venuebook/domain/repositories/app_settings_repository.dart';
import 'package:venuebook/presentation/screens/dashboard/dashboard_screen.dart';

import 'support/fake_dashboard_report_repository.dart';
import 'support/in_memory_attachment_repository.dart';
import 'support/in_memory_expense_repository.dart';
import 'support/in_memory_expense_type_repository.dart';
import 'support/in_memory_account_owner_repository.dart';
import 'support/in_memory_location_repository.dart';
import 'support/in_memory_owner_withdrawal_repository.dart';
import 'support/in_memory_sale_repository.dart';
import 'support/in_memory_sales_category_repository.dart';
import 'support/in_memory_missed_day_notification_repository.dart';

void main() {
  testWidgets('renders dashboard shell with quick actions', (tester) async {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.window.physicalSizeTestValue = const Size(1600, 1000);
    binding.window.devicePixelRatioTestValue = 1.0;
    addTearDown(() {
      binding.window.clearPhysicalSizeTestValue();
      binding.window.clearDevicePixelRatioTestValue();
    });

    final repository = InMemoryLocationRepository();
    final saleRepository = InMemorySaleRepository();
    final expenseRepository = InMemoryExpenseRepository();
    final accountOwnerRepository = InMemoryAccountOwnerRepository();
    final ownerWithdrawalRepository = InMemoryOwnerWithdrawalRepository();
    final now = DateTime.utc(2025, 11, 24);
    final expenseTypeRepository = InMemoryExpenseTypeRepository([
      ExpenseType(id: 'salary', name: 'Salary', createdAt: now, updatedAt: now),
    ]);
    final missedNotificationRepository =
        InMemoryMissedDayNotificationRepository();
    final backupRepository = _MemoryBackupRepository();
    final backupService = _FakeBackupService();
    final salesCategoryRepository = InMemorySalesCategoryRepository();
    final attachmentRepository = InMemoryAttachmentRepository();
    final attachmentStorage = AttachmentFileStorage();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          locationRepositoryProvider.overrideWithValue(repository),
          saleRepositoryProvider.overrideWithValue(saleRepository),
          expenseRepositoryProvider.overrideWithValue(expenseRepository),
          expenseTypeRepositoryProvider.overrideWithValue(
            expenseTypeRepository,
          ),
          accountOwnerRepositoryProvider.overrideWithValue(
            accountOwnerRepository,
          ),
          ownerWithdrawalRepositoryProvider.overrideWithValue(
            ownerWithdrawalRepository,
          ),
          missedDayNotificationRepositoryProvider.overrideWithValue(
            missedNotificationRepository,
          ),
          salesCategoryRepositoryProvider.overrideWithValue(
            salesCategoryRepository,
          ),
          missedDayDetectionServiceProvider.overrideWithValue(
            MissedDayDetectionService(
              saleRepository: saleRepository,
              expenseRepository: expenseRepository,
              notificationRepository: missedNotificationRepository,
              nowProvider: () => now,
            ),
          ),
          backupRepositoryProvider.overrideWithValue(backupRepository),
          backupServiceProvider.overrideWithValue(backupService),
          appSettingsRepositoryProvider.overrideWithValue(
            _FakeAppSettingsRepository(),
          ),
          attachmentRepositoryProvider.overrideWithValue(attachmentRepository),
          attachmentStorageProvider.overrideWithValue(attachmentStorage),
          dashboardReportRepositoryProvider.overrideWithValue(
            FakeDashboardReportRepository(
              saleRepository: saleRepository,
              expenseRepository: expenseRepository,
              locationRepository: repository,
              salesCategoryRepository: salesCategoryRepository,
            ),
          ),
        ],
        child: const VenueBookApp(),
      ),
    );

    await tester.pumpAndSettle();

    var dashboardIcon = find.byIcon(Icons.dashboard_outlined);
    if (dashboardIcon.evaluate().isEmpty) {
      dashboardIcon = find.byIcon(Icons.dashboard);
    }
    if (dashboardIcon.evaluate().isNotEmpty) {
      await tester.tap(dashboardIcon.first);
      await tester.pumpAndSettle();
    }

    final scrollableFinder = find
        .descendant(
          of: find.byType(DashboardScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Add Sale'),
      200,
      scrollable: scrollableFinder,
    );
    expect(find.text('Add Sale'), findsOneWidget);
    expect(find.text('Add Expense'), findsOneWidget);
  });
}

class _MemoryBackupRepository implements BackupRepository {
  final List<BackupRecord> _records = [];

  @override
  Future<BackupRecord> create(BackupRecord record) async {
    _records.add(record);
    return record;
  }

  @override
  Future<void> delete(String id) async {
    _records.removeWhere((element) => element.id == id);
  }

  @override
  Future<List<BackupRecord>> fetchAll() async => List.unmodifiable(_records);

  @override
  Future<BackupRecord?> fetchById(String id) async {
    try {
      return _records.firstWhere((element) => element.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<BackupRecord?> fetchLatest() async {
    if (_records.isEmpty) {
      return null;
    }
    return _records.reduce(
      (a, b) => a.backupDate.isAfter(b.backupDate) ? a : b,
    );
  }
}

class _FakeBackupService implements BackupService {
  @override
  Future<BackupSummary> createBackup({String backupType = 'manual'}) async {
    return BackupSummary(
      filePath: '/tmp/$backupType.json',
      fileSize: 1,
      createdAt: DateTime.utc(2025, 1, 1),
      metadata: const {},
    );
  }

  @override
  Future<void> deleteBackupFile(String filePath) async {}

  @override
  Future<void> restoreFromFile(String filePath) async {}

  @override
  Future<String> ensureBackupDirectory() async => '/tmp/backups';

  @override
  Future<List<String>> scanBackupDirectory() async => [];
}

class _FakeAppSettingsRepository implements AppSettingsRepository {
  final Map<String, String> _store = {};

  @override
  Future<String?> read(String key) async => _store[key];

  @override
  Future<void> upsert(String key, String value) async {
    _store[key] = value;
  }
}
