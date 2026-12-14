import 'package:ceylon_odyssey/features/favourites/data/favourites_repository.dart';
import 'package:ceylon_odyssey/features/favourites/viewmodels/favourites_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('favourites can be added and removed', () async {
    final store = _MemoryFavouriteIdStore();
    final repository = SharedPreferencesFavouritesRepository(store: store);
    final container = ProviderContainer(
      overrides: [favouritesRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    await container.read(favouritesViewModelProvider.future);
    await container.read(favouritesViewModelProvider.notifier).toggle('ella');
    expect(container.read(favouritesViewModelProvider).value, {'ella'});

    await container.read(favouritesViewModelProvider.notifier).toggle('ella');
    expect(container.read(favouritesViewModelProvider).value, isEmpty);
  });

  test(
    'favourite IDs persist after the provider container is recreated',
    () async {
      final store = _MemoryFavouriteIdStore();
      final repository = SharedPreferencesFavouritesRepository(store: store);
      final firstContainer = ProviderContainer(
        overrides: [favouritesRepositoryProvider.overrideWithValue(repository)],
      );
      await firstContainer.read(favouritesViewModelProvider.future);
      await firstContainer
          .read(favouritesViewModelProvider.notifier)
          .toggle('sigiriya');
      firstContainer.dispose();

      final restartedContainer = ProviderContainer(
        overrides: [favouritesRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(restartedContainer.dispose);
      expect(
        await restartedContainer.read(favouritesViewModelProvider.future),
        {'sigiriya'},
      );
    },
  );
}

class _MemoryFavouriteIdStore implements FavouriteIdStore {
  List<String>? values;

  @override
  Future<List<String>?> readStringList(String key) async => values;

  @override
  Future<void> writeStringList(String key, List<String> values) async {
    this.values = List<String>.of(values);
  }
}
