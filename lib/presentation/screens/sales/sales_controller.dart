import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/providers/attachment_providers.dart';
import 'package:venuebook/application/providers/location_providers.dart';
import 'package:venuebook/application/providers/sale_providers.dart';
import 'package:venuebook/application/providers/sales_category_providers.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/use_cases/attachment/attachment_use_cases.dart';
import 'package:venuebook/application/use_cases/sale/sale_use_cases.dart';
import 'package:venuebook/application/use_cases/sales_category/sales_category_use_cases.dart';
import 'package:venuebook/application/providers/data_refresh_provider.dart';
import 'package:venuebook/domain/entities/attachment.dart';
import 'package:venuebook/domain/entities/sale.dart';
import 'package:venuebook/domain/repositories/location_repository.dart';
import 'package:venuebook/application/services/app_logger.dart';
import 'package:venuebook/presentation/screens/sales/widgets/sales_form_dialog.dart';
import 'package:venuebook/presentation/widgets/attachments/attachment_draft.dart';
import 'package:venuebook/presentation/widgets/filters/date_range_filter_chip.dart';
import 'package:venuebook/presentation/shared/sort_direction.dart';
import 'package:venuebook/presentation/shared/calendar_period_utils.dart';

class SalesState {
  const SalesState({
    required this.sales,
    required this.isLoading,
    required this.isSaving,
    required this.isPaging,
    required this.hasMore,
    required this.locationNames,
    required this.categoryNames,
    required this.sortDirection,
    this.errorMessage,
    this.filterStart,
    this.filterEnd,
    this.locationId,
  });

  factory SalesState.initial() {
    final now = DateTime.now();
    return SalesState(
      sales: const [],
      isLoading: false,
      isSaving: false,
      isPaging: false,
      hasMore: false,
      locationNames: const {},
      categoryNames: const {},
      sortDirection: SortDirection.descending,
      filterStart: rangeStartUtc(startOfCurrentMonth(now)),
      filterEnd: rangeEndUtc(endOfCurrentMonth(now)),
    );
  }

  final List<Sale> sales;
  final bool isLoading;
  final bool isSaving;
  final bool isPaging;
  final bool hasMore;
  final Map<String, String> locationNames;
  final Map<String, String> categoryNames;
  final SortDirection sortDirection;
  final String? errorMessage;
  final DateTime? filterStart;
  final DateTime? filterEnd;
  final String? locationId;

  SalesState copyWith({
    List<Sale>? sales,
    bool? isLoading,
    bool? isSaving,
    bool? isPaging,
    bool? hasMore,
    Map<String, String>? locationNames,
    Map<String, String>? categoryNames,
    SortDirection? sortDirection,
    String? errorMessage,
    bool clearError = false,
    DateTime? filterStart,
    DateTime? filterEnd,
    String? locationId,
  }) {
    return SalesState(
      sales: sales ?? this.sales,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      isPaging: isPaging ?? this.isPaging,
      hasMore: hasMore ?? this.hasMore,
      locationNames: locationNames ?? this.locationNames,
      categoryNames: categoryNames ?? this.categoryNames,
      sortDirection: sortDirection ?? this.sortDirection,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      filterStart: filterStart ?? this.filterStart,
      filterEnd: filterEnd ?? this.filterEnd,
      locationId: locationId ?? this.locationId,
    );
  }

  String? locationNameFor(String id) => locationNames[id];
  String? categoryNameFor(String? id) => id != null ? categoryNames[id] : null;
}

class SalesController extends StateNotifier<SalesState> {
  SalesController({
    required this.createSaleUseCase,
    required this.updateSaleUseCase,
    required this.deleteSaleUseCase,
    required this.getSalesByDateRangeUseCase,
    required this.locationRepository,
    required this.getSalesCategoriesUseCase,
    required this.dataRefreshNotifier,
    required this.createAttachmentUseCase,
    required this.deleteAttachmentsForReferenceUseCase,
  }) : super(SalesState.initial());

  final CreateSaleUseCase createSaleUseCase;
  final UpdateSaleUseCase updateSaleUseCase;
  final DeleteSaleUseCase deleteSaleUseCase;
  final GetSalesByDateRangeUseCase getSalesByDateRangeUseCase;
  final LocationRepository locationRepository;
  final GetSalesCategoriesUseCase getSalesCategoriesUseCase;
  final DataRefreshNotifier dataRefreshNotifier;
  final CreateAttachmentUseCase createAttachmentUseCase;
  final DeleteAttachmentsForReferenceUseCase
  deleteAttachmentsForReferenceUseCase;

  bool _loaded = false;
  static const _pageSize = 50;
  int _nextOffset = 0;

  Future<void> ensureLoaded() async {
    if (!_loaded) {
      await refresh();
      _loaded = true;
    }
  }

  Future<void> refresh() async {
    final now = DateTime.now();
    final start = state.filterStart ?? rangeStartUtc(now);
    final end = state.filterEnd ?? rangeEndUtc(now);
    _nextOffset = 0;
    state = state.copyWith(
      isLoading: true,
      isPaging: false,
      hasMore: false,
      clearError: true,
    );
    final result = await getSalesByDateRangeUseCase.execute(
      start: start,
      end: end,
      locationId: state.locationId,
      limit: _pageSize,
      offset: 0,
    );
    if (result.isSuccess) {
      final locations = await locationRepository.fetchLocations(
        includeInactive: true,
      );
      final locationNames = {
        for (final location in locations) location.id: location.name,
      };
      final categoriesResult = await getSalesCategoriesUseCase.execute(
        includeInactive: false,
      );
      final categoryNames = categoriesResult.isSuccess
          ? {
              for (final category in categoriesResult.data!)
                category.id: category.name,
            }
          : <String, String>{};
      final fetched = result.data!;
      _nextOffset = fetched.length;
      final hasMore = fetched.length == _pageSize;
      state = state.copyWith(
        sales: _sortSales(fetched),
        isLoading: false,
        isSaving: false,
        isPaging: false,
        hasMore: hasMore,
        locationNames: locationNames,
        categoryNames: categoryNames,
      );
    } else {
      _logFailure('refresh', result.error ?? 'Unknown error');
      state = state.copyWith(
        isLoading: false,
        isSaving: false,
        hasMore: false,
        isPaging: false,
        errorMessage: result.error,
      );
    }
  }

  Future<void> loadMore() async {
    if (state.isPaging || !state.hasMore) {
      return;
    }
    state = state.copyWith(isPaging: true);
    final now = DateTime.now();
    final start = state.filterStart ?? rangeStartUtc(now);
    final end = state.filterEnd ?? rangeEndUtc(now);
    final result = await getSalesByDateRangeUseCase.execute(
      start: start,
      end: end,
      locationId: state.locationId,
      limit: _pageSize,
      offset: _nextOffset,
    );
    if (!result.isSuccess) {
      _logFailure('loadMore', result.error ?? 'Unknown error');
      state = state.copyWith(isPaging: false, errorMessage: result.error);
      return;
    }
    final fetched = result.data!;
    _nextOffset += fetched.length;
    final hasMore = fetched.length == _pageSize;
    final combined = [...state.sales, ...fetched];
    state = state.copyWith(
      sales: _sortSales(combined),
      isPaging: false,
      hasMore: hasMore,
    );
  }

  Future<UseCaseResult<Sale>> createSale(SaleFormResult submission) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await createSaleUseCase.execute(submission.input);
    if (result.isSuccess) {
      final attachmentError = await _saveAttachments(
        result.data!,
        submission.attachments,
      );
      if (attachmentError != null) {
        state = state.copyWith(errorMessage: attachmentError);
      }
      dataRefreshNotifier.emit(DataRefreshTopic.sales);
      await refresh();
    } else {
      _logFailure('createSale', result.error ?? 'Unknown error');
      state = state.copyWith(isSaving: false, errorMessage: result.error);
    }
    return result;
  }

  Future<UseCaseResult<Sale>> updateSale(
    String id,
    SaleFormResult submission,
  ) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await updateSaleUseCase.execute(
      saleId: id,
      input: submission.input,
    );
    if (result.isSuccess) {
      final attachmentError = await _saveAttachments(
        result.data!,
        submission.attachments,
      );
      if (attachmentError != null) {
        state = state.copyWith(errorMessage: attachmentError);
      }
      dataRefreshNotifier.emit(DataRefreshTopic.sales);
      await refresh();
    } else {
      _logFailure('updateSale', result.error ?? 'Unknown error');
      state = state.copyWith(isSaving: false, errorMessage: result.error);
    }
    return result;
  }

  Future<UseCaseResult<void>> deleteSale(String id) async {
    state = state.copyWith(isSaving: true, clearError: true);
    final result = await deleteSaleUseCase.execute(id);
    if (result.isSuccess) {
      await deleteAttachmentsForReferenceUseCase.execute(
        referenceType: AttachmentReferenceType.sale,
        referenceId: id,
      );
      dataRefreshNotifier.emit(DataRefreshTopic.sales);
      await refresh();
    } else {
      _logFailure('deleteSale', result.error ?? 'Unknown error');
      state = state.copyWith(isSaving: false, errorMessage: result.error);
    }
    return result;
  }

  void _logFailure(String operation, String message) {
    AppLogger.error('SalesController $operation failed: $message');
  }

  void setFilters({DateTime? start, DateTime? end, String? locationId}) {
    state = state.copyWith(
      filterStart: start ?? state.filterStart,
      filterEnd: end ?? state.filterEnd,
      locationId: locationId ?? state.locationId,
    );
  }

  void setSortDirection(SortDirection direction) {
    if (state.sortDirection == direction) {
      return;
    }
    final sorted = _sortSales(state.sales, direction: direction);
    state = state.copyWith(sortDirection: direction, sales: sorted);
  }

  void dismissError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  List<Sale> _sortSales(List<Sale> sales, {SortDirection? direction}) {
    final effectiveDirection = direction ?? state.sortDirection;
    final sorted = [...sales]
      ..sort((a, b) {
        final dateCompare = b.transactionDate.compareTo(a.transactionDate);
        if (dateCompare != 0) {
          return dateCompare;
        }
        return b.createdAt.compareTo(a.createdAt);
      });
    if (effectiveDirection == SortDirection.ascending) {
      return sorted.reversed.toList(growable: false);
    }
    return sorted;
  }

  Future<String?> _saveAttachments(
    Sale sale,
    List<AttachmentDraft> attachments,
  ) async {
    if (attachments.isEmpty) {
      return null;
    }
    for (final draft in attachments) {
      final result = await createAttachmentUseCase.execute(
        AttachmentFileInput(
          referenceType: AttachmentReferenceType.sale,
          referenceId: sale.id,
          originalFileName: draft.fileName,
          mimeType: draft.mimeType,
          bytes: draft.bytes,
        ),
      );
      if (!result.isSuccess) {
        return result.error ?? 'Failed to save attachment.';
      }
    }
    return null;
  }
}

final salesControllerProvider =
    StateNotifierProvider<SalesController, SalesState>((ref) {
      final controller = SalesController(
        createSaleUseCase: ref.watch(createSaleUseCaseProvider),
        updateSaleUseCase: ref.watch(updateSaleUseCaseProvider),
        deleteSaleUseCase: ref.watch(deleteSaleUseCaseProvider),
        getSalesByDateRangeUseCase: ref.watch(
          getSalesByDateRangeUseCaseProvider,
        ),
        locationRepository: ref.watch(locationRepositoryProvider),
        getSalesCategoriesUseCase: ref.watch(getSalesCategoriesUseCaseProvider),
        dataRefreshNotifier: ref.read(dataRefreshProvider.notifier),
        createAttachmentUseCase: ref.watch(createAttachmentUseCaseProvider),
        deleteAttachmentsForReferenceUseCase: ref.watch(
          deleteAttachmentsForReferenceUseCaseProvider,
        ),
      );
      Future.microtask(controller.ensureLoaded);
      ref.listen<DataRefreshEvent?>(dataRefreshProvider, (_, event) {
        if (event == null || !controller.mounted) {
          return;
        }
        switch (event.topic) {
          case DataRefreshTopic.locations:
          case DataRefreshTopic.salesCategories:
            controller.refresh();
            break;
          default:
            break;
        }
      });
      return controller;
    });
