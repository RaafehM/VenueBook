enum ThemePreference { system, light, dark }

extension ThemePreferenceStorage on ThemePreference {
  String get storageValue => name;

  static ThemePreference fromStorage(String? value) {
    if (value == ThemePreference.dark.storageValue) {
      return ThemePreference.dark;
    }
    if (value == ThemePreference.light.storageValue) {
      return ThemePreference.light;
    }
    return ThemePreference.system;
  }
}
