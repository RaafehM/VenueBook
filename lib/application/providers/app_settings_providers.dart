import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:venuebook/application/providers/location_providers.dart';
import 'package:venuebook/domain/repositories/app_settings_repository.dart';
import 'package:venuebook/infrastructure/database/sqlite_app_settings_repository.dart';

final appSettingsRepositoryProvider =
    Provider<AppSettingsRepository>((ref) {
      final database = ref.watch(databaseProvider);
      return SqliteAppSettingsRepository(database);
    });


