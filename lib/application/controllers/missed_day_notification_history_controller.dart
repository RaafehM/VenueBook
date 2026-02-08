import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/application/services/missed_day_detection_service.dart';
import 'package:venuebook/domain/entities/missed_day_notification.dart';
import 'package:venuebook/domain/repositories/missed_day_notification_repository.dart';

class MissedDayNotificationHistoryState {
  const MissedDayNotificationHistoryState({
    required this.range,
    required this.notifications,
    this.isLoading = false,
    this.isRestoring = false,
    this.errorMessage,
  });

  factory MissedDayNotificationHistoryState.initial(DateTimeRange range) {
    return MissedDayNotificationHistoryState(
      range: range,
      notifications: const [],
      isLoading: true,
    );
  }

  final DateTimeRange range;
  final List<MissedDayNotification> notifications;
  final bool isLoading;
  final bool isRestoring;
  final String? errorMessage;

  MissedDayNotificationHistoryState copyWith({
    DateTimeRange? range,
    List<MissedDayNotification>? notifications,
    bool? isLoading,
    bool? isRestoring,
    String? errorMessage,
    bool clearError = false,
  }) {
    return MissedDayNotificationHistoryState(
      range: range ?? this.range,
      notifications: notifications ?? this.notifications,
      isLoading: isLoading ?? this.isLoading,
      isRestoring: isRestoring ?? this.isRestoring,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class MissedDayNotificationHistoryController
    extends StateNotifier<MissedDayNotificationHistoryState> {
  MissedDayNotificationHistoryController({
    required this.repository,
    required this.detectionService,
    required DateTimeRange initialRange,
  }) : super(MissedDayNotificationHistoryState.initial(initialRange)) {
    Future.microtask(load);
  }

  final MissedDayNotificationRepository repository;
  final MissedDayDetectionService detectionService;

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final history = await repository.fetchHistory(
        start: _startOfDayUtc(state.range.start),
        end: _startOfDayUtc(state.range.end),
      );
      if (!mounted) {
        return;
      }
      state = state.copyWith(
        isLoading: false,
        notifications: history,
        clearError: true,
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to load notifications.',
      );
    }
  }

  Future<UseCaseResult<void>> dismissNotification(String id) async {
    state = state.copyWith(isRestoring: true, clearError: true);
    final result = await detectionService.dismissNotification(id);
    if (!result.isSuccess) {
      state = state.copyWith(
        isRestoring: false,
        errorMessage: result.error,
      );
      return result;
    }
    await load();
    if (!mounted) {
      return result;
    }
    state = state.copyWith(isRestoring: false);
    return result;
  }

  Future<UseCaseResult<void>> restoreNotification(String id) async {
    state = state.copyWith(isRestoring: true, clearError: true);
    final result = await detectionService.restoreNotification(id);
    if (!result.isSuccess) {
      state = state.copyWith(
        isRestoring: false,
        errorMessage: result.error,
      );
      return result;
    }
    await load();
    if (!mounted) {
      return result;
    }
    state = state.copyWith(isRestoring: false);
    return result;
  }

  DateTime _startOfDayUtc(DateTime value) {
    final utc = value.toUtc();
    return DateTime.utc(utc.year, utc.month, utc.day);
  }
}


