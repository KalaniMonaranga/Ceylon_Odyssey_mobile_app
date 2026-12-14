import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/favourites_repository.dart';

final favouritesRepositoryProvider = Provider<FavouritesRepository>(
  (ref) => SharedPreferencesFavouritesRepository(),
);

final favouritesViewModelProvider =
    AsyncNotifierProvider<FavouritesViewModel, Set<String>>(
      FavouritesViewModel.new,
    );

class FavouritesViewModel extends AsyncNotifier<Set<String>> {
  Future<void> _saveQueue = Future<void>.value();

  @override
  Future<Set<String>> build() =>
      ref.watch(favouritesRepositoryProvider).loadDestinationIds();

  bool contains(String destinationId) =>
      state.asData?.value.contains(destinationId) ?? false;

  Future<void> toggle(String destinationId) async {
    final current = state.asData?.value;
    if (current == null) {
      throw StateError('Favourites are not loaded yet.');
    }

    final next = Set<String>.of(current);
    if (!next.add(destinationId)) next.remove(destinationId);
    state = AsyncData(next);

    final repository = ref.read(favouritesRepositoryProvider);
    final save = _saveQueue.then((_) => repository.saveDestinationIds(next));
    _saveQueue = save.catchError((Object _) {});

    try {
      await save;
    } catch (_) {
      if (identical(state.asData?.value, next)) state = AsyncData(current);
      rethrow;
    }
  }
}
