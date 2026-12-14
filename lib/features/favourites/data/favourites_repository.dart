import 'package:shared_preferences/shared_preferences.dart';

abstract interface class FavouritesRepository {
  Future<Set<String>> loadDestinationIds();

  Future<void> saveDestinationIds(Set<String> destinationIds);
}

abstract interface class FavouriteIdStore {
  Future<List<String>?> readStringList(String key);

  Future<void> writeStringList(String key, List<String> values);
}

class SharedPreferencesFavouriteIdStore implements FavouriteIdStore {
  SharedPreferencesFavouriteIdStore({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const storageKey = 'ceylon_odyssey_favourite_destination_ids';

  final SharedPreferencesAsync _preferences;

  @override
  Future<List<String>?> readStringList(String key) =>
      _preferences.getStringList(key);

  @override
  Future<void> writeStringList(String key, List<String> values) =>
      _preferences.setStringList(key, values);
}

class SharedPreferencesFavouritesRepository implements FavouritesRepository {
  SharedPreferencesFavouritesRepository({FavouriteIdStore? store})
    : _store = store ?? SharedPreferencesFavouriteIdStore();

  final FavouriteIdStore _store;

  @override
  Future<Set<String>> loadDestinationIds() async =>
      (await _store.readStringList(
                SharedPreferencesFavouriteIdStore.storageKey,
              ) ??
              const <String>[])
          .toSet();

  @override
  Future<void> saveDestinationIds(Set<String> destinationIds) =>
      _store.writeStringList(
        SharedPreferencesFavouriteIdStore.storageKey,
        destinationIds.toList()..sort(),
      );
}
