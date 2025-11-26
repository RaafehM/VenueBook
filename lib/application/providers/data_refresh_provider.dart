import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Topics that can trigger downstream data reloads across the UI.
enum DataRefreshTopic {
  sales,
  expenses,
  withdrawals,
  locations,
  owners,
  salesCategories,
  expenseTypes,
}

class DataRefreshEvent {
  const DataRefreshEvent({required this.topic, required this.timestamp});

  final DataRefreshTopic topic;
  final DateTime timestamp;
}

class DataRefreshNotifier extends StateNotifier<DataRefreshEvent?> {
  DataRefreshNotifier() : super(null);

  void emit(DataRefreshTopic topic) {
    state = DataRefreshEvent(topic: topic, timestamp: DateTime.now());
  }
}

final dataRefreshProvider =
    StateNotifierProvider<DataRefreshNotifier, DataRefreshEvent?>(
      (ref) => DataRefreshNotifier(),
    );
