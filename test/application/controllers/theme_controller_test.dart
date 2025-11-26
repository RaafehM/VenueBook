import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/controllers/theme_controller.dart';
import 'package:venuebook/domain/entities/theme_preference.dart';
import 'package:venuebook/domain/repositories/app_settings_repository.dart';

class _FakeAppSettingsRepository implements AppSettingsRepository {
  final Map<String, String> store;

  _FakeAppSettingsRepository(this.store);

  @override
  Future<String?> read(String key) async => store[key];

  @override
  Future<void> upsert(String key, String value) async {
    store[key] = value;
  }
}

void main() {
  test('defaults to system when no preference stored', () async {
    final repository = _FakeAppSettingsRepository({});

    final controller = ThemeController(settingsRepository: repository);
    await Future<void>.delayed(Duration.zero);

    expect(controller.state, ThemePreference.system);
  });

  test('restores persisted theme preference', () async {
    final repository = _FakeAppSettingsRepository({
      'app_theme_preference': ThemePreference.dark.storageValue,
    });

    final controller = ThemeController(settingsRepository: repository);
    await Future<void>.delayed(Duration.zero);

    expect(controller.state, ThemePreference.dark);
  });

  test('persists new preference on change', () async {
    final repository = _FakeAppSettingsRepository({});
    final controller = ThemeController(settingsRepository: repository);

    await controller.setTheme(ThemePreference.dark);

    expect(controller.state, ThemePreference.dark);
    expect(
      await repository.read('app_theme_preference'),
      ThemePreference.dark.storageValue,
    );

    await controller.setTheme(ThemePreference.system);
    expect(controller.state, ThemePreference.system);
    expect(
      await repository.read('app_theme_preference'),
      ThemePreference.system.storageValue,
    );
  });
}
