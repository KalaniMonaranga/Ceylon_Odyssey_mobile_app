import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class ThemePreferenceRepository {
  Future<ThemeMode> loadThemeMode();

  Future<void> saveThemeMode(ThemeMode mode);
}

abstract interface class ThemeModeStore {
  Future<String?> read(String key);

  Future<void> write(String key, String value);
}

class SharedPreferencesThemeModeStore implements ThemeModeStore {
  SharedPreferencesThemeModeStore({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const storageKey = 'ceylon_odyssey_theme_mode';

  final SharedPreferencesAsync _preferences;

  @override
  Future<String?> read(String key) => _preferences.getString(key);

  @override
  Future<void> write(String key, String value) =>
      _preferences.setString(key, value);
}

class SharedPreferencesThemePreferenceRepository
    implements ThemePreferenceRepository {
  SharedPreferencesThemePreferenceRepository({ThemeModeStore? store})
    : _store = store ?? SharedPreferencesThemeModeStore();

  final ThemeModeStore _store;

  @override
  Future<ThemeMode> loadThemeMode() async {
    final value = await _store.read(SharedPreferencesThemeModeStore.storageKey);
    return ThemeMode.values.where((mode) => mode.name == value).firstOrNull ??
        ThemeMode.system;
  }

  @override
  Future<void> saveThemeMode(ThemeMode mode) =>
      _store.write(SharedPreferencesThemeModeStore.storageKey, mode.name);
}
