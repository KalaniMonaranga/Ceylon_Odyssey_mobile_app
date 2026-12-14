import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'theme_preference_repository.dart';

final themePreferenceRepositoryProvider = Provider<ThemePreferenceRepository>(
  (ref) => SharedPreferencesThemePreferenceRepository(),
);

final themePreferenceViewModelProvider =
    AsyncNotifierProvider<ThemePreferenceViewModel, ThemeMode>(
      ThemePreferenceViewModel.new,
    );

class ThemePreferenceViewModel extends AsyncNotifier<ThemeMode> {
  Future<void> _writeQueue = Future<void>.value();

  @override
  Future<ThemeMode> build() =>
      ref.watch(themePreferenceRepositoryProvider).loadThemeMode();

  Future<void> setMode(ThemeMode mode) async {
    final previous = state.asData?.value;
    if (previous == null) throw StateError('Theme preference is not loaded.');
    if (previous == mode) return;

    state = AsyncData(mode);
    final repository = ref.read(themePreferenceRepositoryProvider);
    final write = _writeQueue.then((_) => repository.saveThemeMode(mode));
    _writeQueue = write.catchError((Object _) {});
    try {
      await write;
    } catch (_) {
      if (state.asData?.value == mode) state = AsyncData(previous);
      rethrow;
    }
  }
}
