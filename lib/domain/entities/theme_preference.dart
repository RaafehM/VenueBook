enum ThemePreference { light, dark }

extension ThemePreferenceStorage on ThemePreference {
  String get storageValue => name;

  static ThemePreference fromStorage(String? value) {
    if (value == ThemePreference.dark.storageValue) {
      return ThemePreference.dark;
    }
    return ThemePreference.light;
  }
}


