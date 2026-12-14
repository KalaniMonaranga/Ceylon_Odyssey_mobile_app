import 'package:ceylon_odyssey/core/theme/theme_preference_repository.dart';
import 'package:ceylon_odyssey/core/theme/theme_preference_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test(
    'supports system, light and dark modes and persists selection',
    () async {
      final store = _MemoryThemeModeStore();
      final repository = SharedPreferencesThemePreferenceRepository(
        store: store,
      );
      final container = ProviderContainer(
        overrides: [
          themePreferenceRepositoryProvider.overrideWithValue(repository),
        ],
      );
      await container.read(themePreferenceViewModelProvider.future);
      final viewModel = container.read(
        themePreferenceViewModelProvider.notifier,
      );

      await viewModel.setMode(ThemeMode.light);
      expect(
        container.read(themePreferenceViewModelProvider).value,
        ThemeMode.light,
      );
      await viewModel.setMode(ThemeMode.dark);
      expect(
        container.read(themePreferenceViewModelProvider).value,
        ThemeMode.dark,
      );
      await viewModel.setMode(ThemeMode.system);
      expect(
        container.read(themePreferenceViewModelProvider).value,
        ThemeMode.system,
      );
      container.dispose();

      final restartedContainer = ProviderContainer(
        overrides: [
          themePreferenceRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(restartedContainer.dispose);
      expect(
        await restartedContainer.read(themePreferenceViewModelProvider.future),
        ThemeMode.system,
      );
    },
  );

  test(
    'restores the persisted dark preference after provider recreation',
    () async {
      final repository = SharedPreferencesThemePreferenceRepository(
        store: _MemoryThemeModeStore(),
      );
      final initial = ProviderContainer(
        overrides: [
          themePreferenceRepositoryProvider.overrideWithValue(repository),
        ],
      );
      await initial.read(themePreferenceViewModelProvider.future);
      await initial
          .read(themePreferenceViewModelProvider.notifier)
          .setMode(ThemeMode.dark);
      initial.dispose();

      final restarted = ProviderContainer(
        overrides: [
          themePreferenceRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(restarted.dispose);
      expect(
        await restarted.read(themePreferenceViewModelProvider.future),
        ThemeMode.dark,
      );
    },
  );
}

class _MemoryThemeModeStore implements ThemeModeStore {
  String? value;

  @override
  Future<String?> read(String key) async => value;

  @override
  Future<void> write(String key, String value) async {
    this.value = value;
  }
}
