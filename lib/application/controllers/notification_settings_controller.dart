import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/results/use_case_result.dart';
import 'package:venuebook/domain/entities/missed_day_notification_settings.dart';
import 'package:venuebook/domain/repositories/app_settings_repository.dart';

class NotificationSettingsState {
  const NotificationSettingsState({
    required this.settings,
    this.isLoading = true,
    this.isSaving = false,
    this.errorMessage,
  });

  factory NotificationSettingsState.initial() => NotificationSettingsState(
    settings: const MissedDayNotificationSettings(),
  );

  final MissedDayNotificationSettings settings;
  final bool isLoading;
  final bool isSaving;
  final String? errorMessage;

  NotificationSettingsState copyWith({
    MissedDayNotificationSettings? settings,
    bool? isLoading,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return NotificationSettingsState(
      settings: settings ?? this.settings,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class NotificationSettingsController
    extends StateNotifier<NotificationSettingsState> {
  NotificationSettingsController({required this.settingsRepository})
    : super(NotificationSettingsState.initial()) {
    _restore();
  }

  final AppSettingsRepository settingsRepository;

  static const _settingsKey = 'missed_day_notification_settings';

  Future<void> _restore() async {
    try {
      final stored = await settingsRepository.read(_settingsKey);
      if (!mounted) {
        return;
      }
      if (stored == null) {
        await settingsRepository.upsert(
          _settingsKey,
          state.settings.toStorage(),
        );
        state = state.copyWith(isLoading: false, clearError: true);
        return;
      }
      final resolved = MissedDayNotificationSettings.fromStorage(stored);
      state = state.copyWith(
        settings: resolved,
        isLoading: false,
        clearError: true,
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to load notification settings.',
      );
    }
  }

  void dismissError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  Future<UseCaseResult<MissedDayNotificationSettings>> setEnabled(
    bool enabled,
  ) {
    return _save(state.settings.copyWith(isEnabled: enabled));
  }

  Future<UseCaseResult<MissedDayNotificationSettings>> setLookbackDays(
    int days,
  ) {
    if (days < MissedDayNotificationSettings.minLookbackDays ||
        days > MissedDayNotificationSettings.maxLookbackDays) {
      return Future.value(
        UseCaseResult.failure(
          'Lookback must be between '
          '${MissedDayNotificationSettings.minLookbackDays} and '
          '${MissedDayNotificationSettings.maxLookbackDays} days.',
        ),
      );
    }
    return _save(state.settings.copyWith(lookbackDays: days));
  }

  Future<UseCaseResult<MissedDayNotificationSettings>> setRequireSales(
    bool require,
  ) {
    if (!require && !state.settings.requireExpenses) {
      return Future.value(
        UseCaseResult.failure('At least one entry type must remain enabled.'),
      );
    }
    return _save(state.settings.copyWith(requireSales: require));
  }

  Future<UseCaseResult<MissedDayNotificationSettings>> setRequireExpenses(
    bool require,
  ) {
    if (!require && !state.settings.requireSales) {
      return Future.value(
        UseCaseResult.failure('At least one entry type must remain enabled.'),
      );
    }
    return _save(state.settings.copyWith(requireExpenses: require));
  }

  Future<UseCaseResult<MissedDayNotificationSettings>> setHistoryRangeDays(
    int days,
  ) {
    if (days < MissedDayNotificationSettings.minLookbackDays ||
        days > MissedDayNotificationSettings.maxLookbackDays) {
      return Future.value(
        UseCaseResult.failure(
          'History range must be between '
          '${MissedDayNotificationSettings.minLookbackDays} and '
          '${MissedDayNotificationSettings.maxLookbackDays} days.',
        ),
      );
    }
    final next = state.settings.copyWith(historyRangeDays: days);
    return _save(next);
  }

  Future<UseCaseResult<MissedDayNotificationSettings>> _save(
    MissedDayNotificationSettings next,
  ) async {
    state = state.copyWith(isSaving: true, settings: next, clearError: true);
    try {
      await settingsRepository.upsert(_settingsKey, next.toStorage());
      if (!mounted) {
        return UseCaseResult.success(next);
      }
      state = state.copyWith(isSaving: false);
      return UseCaseResult.success(next);
    } catch (_) {
      if (mounted) {
        state = state.copyWith(
          isSaving: false,
          errorMessage: 'Failed to save settings. Please try again.',
        );
      }
      return UseCaseResult.failure(
        'Failed to save settings. Please try again.',
      );
    }
  }
}
