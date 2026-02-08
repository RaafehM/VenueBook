import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:venuebook/application/providers/export_providers.dart';
import 'package:venuebook/application/use_cases/export/export_use_cases.dart';
import 'package:venuebook/presentation/widgets/filters/date_range_filter_chip.dart';
import 'package:venuebook/presentation/shared/calendar_period_utils.dart';

class ExportState {
  const ExportState({
    required this.isExporting,
    required this.startDate,
    required this.endDate,
    this.selectedExportType,
    this.selectedFormat,
    this.selectedLocationId,
    this.errorMessage,
  });

  factory ExportState.initial() {
    final now = DateTime.now();
    return ExportState(
      isExporting: false,
      startDate: rangeStartUtc(startOfCurrentMonth(now)),
      endDate: rangeEndUtc(endOfCurrentMonth(now)),
      selectedExportType: ExportType.complete,
      selectedFormat: ExportFormat.excel,
    );
  }

  final bool isExporting;
  final DateTime startDate;
  final DateTime endDate;
  final ExportType? selectedExportType;
  final ExportFormat? selectedFormat;
  final String? selectedLocationId;
  final String? errorMessage;

  DateTimeRange get localRange => resolveLocalRange(
        startDate,
        endDate,
        fallbackDays: 30,
      );

  ExportState copyWith({
    bool? isExporting,
    DateTime? startDate,
    DateTime? endDate,
    ExportType? selectedExportType,
    ExportFormat? selectedFormat,
    String? selectedLocationId,
    bool clearLocation = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ExportState(
      isExporting: isExporting ?? this.isExporting,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      selectedExportType: selectedExportType ?? this.selectedExportType,
      selectedFormat: selectedFormat ?? this.selectedFormat,
      selectedLocationId: clearLocation
          ? null
          : (selectedLocationId ?? this.selectedLocationId),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class ExportController extends StateNotifier<ExportState> {
  ExportController({
    required this.exportDataUseCase,
  }) : super(ExportState.initial());

  final ExportDataUseCase exportDataUseCase;

  Future<void> export() async {
    if (state.isExporting) {
      return;
    }

    final exportType = state.selectedExportType;
    final format = state.selectedFormat;

    if (exportType == null || format == null) {
      state = state.copyWith(
        errorMessage: 'Please select export type and format.',
      );
      return;
    }

    if (state.startDate.isAfter(state.endDate)) {
      state = state.copyWith(
        errorMessage: 'Start date must be before or equal to end date.',
      );
      return;
    }

    state = state.copyWith(isExporting: true, clearError: true);

    try {
      final result = await exportDataUseCase.execute(
        exportType: exportType,
        format: format,
        startDate: state.startDate,
        endDate: state.endDate,
        locationId: state.selectedLocationId,
      );

      if (!result.isSuccess) {
        state = state.copyWith(
          isExporting: false,
          errorMessage: result.error ?? 'Export failed.',
        );
        return;
      }

      // Save file using file_selector
      final filePath = result.data!;
      final file = File(filePath);
      if (!await file.exists()) {
        state = state.copyWith(
          isExporting: false,
          errorMessage: 'Exported file not found.',
        );
        return;
      }

      final extension = format == ExportFormat.csv ? 'csv' : 'xlsx';
      final typeStr = exportType.name;
      final suggestedName = 'venuebooks_${typeStr}_${_formatDateRange(state.startDate, state.endDate)}.$extension';

      final fileBytes = await file.readAsBytes();
      
      // Save to Downloads folder (platform-agnostic)
      final directory = await getDownloadsDirectory() ?? 
          await getApplicationDocumentsDirectory();
      final savePath = path.join(directory.path, suggestedName);

      // Save file to Downloads/Documents folder
      final savedFile = File(savePath);
      await savedFile.writeAsBytes(fileBytes);

      state = state.copyWith(isExporting: false);
    } catch (error) {
      state = state.copyWith(
        isExporting: false,
        errorMessage: 'Export failed: ${error.toString()}',
      );
    }
  }

  void setDateRange(DateTimeRange range) {
    state = state.copyWith(
      startDate: rangeStartUtc(range.start),
      endDate: rangeEndUtc(range.end),
    );
  }

  void setExportType(ExportType type) {
    state = state.copyWith(selectedExportType: type);
  }

  void setFormat(ExportFormat format) {
    state = state.copyWith(selectedFormat: format);
  }

  void setLocation(String? locationId) {
    state = state.copyWith(selectedLocationId: locationId);
  }

  void dismissError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  String _formatDateRange(DateTime start, DateTime end) {
    final startStr = '${start.year}${_pad(start.month)}${_pad(start.day)}';
    final endStr = '${end.year}${_pad(end.month)}${_pad(end.day)}';
    return '${startStr}_$endStr';
  }

  String _pad(int value) {
    return value.toString().padLeft(2, '0');
  }
}

final exportControllerProvider =
    StateNotifierProvider<ExportController, ExportState>((ref) {
  return ExportController(
    exportDataUseCase: ref.watch(exportDataUseCaseProvider),
  );
});

