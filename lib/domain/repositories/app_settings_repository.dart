abstract class AppSettingsRepository {
  Future<String?> read(String key);

  Future<void> upsert(String key, String value);
}


