import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import 'package:venuebook/application/use_cases/location/location_use_cases.dart';
import 'package:venuebook/domain/repositories/location_repository.dart';
import 'package:venuebook/infrastructure/database/sqlite_location_repository.dart';

/// Provides the initialized SQLite [Database]. This must be overridden at app
/// bootstrap (and in tests) to inject the desired database instance.
final databaseProvider = Provider<Database>((ref) {
  throw UnimplementedError('databaseProvider must be overridden');
});

final locationRepositoryProvider = Provider<LocationRepository>((ref) {
  final database = ref.watch(databaseProvider);
  return SqliteLocationRepository(database);
});

final createLocationUseCaseProvider = Provider<CreateLocationUseCase>((ref) {
  final repository = ref.watch(locationRepositoryProvider);
  return CreateLocationUseCase(repository);
});

final updateLocationUseCaseProvider = Provider<UpdateLocationUseCase>((ref) {
  final repository = ref.watch(locationRepositoryProvider);
  return UpdateLocationUseCase(repository);
});

final deleteLocationUseCaseProvider = Provider<DeleteLocationUseCase>((ref) {
  final repository = ref.watch(locationRepositoryProvider);
  return DeleteLocationUseCase(repository);
});

final getLocationsUseCaseProvider = Provider<GetLocationsUseCase>((ref) {
  final repository = ref.watch(locationRepositoryProvider);
  return GetLocationsUseCase(repository);
});

final validateOwnershipSharesUseCaseProvider =
    Provider<ValidateOwnershipSharesUseCase>((ref) {
      return ValidateOwnershipSharesUseCase();
    });
