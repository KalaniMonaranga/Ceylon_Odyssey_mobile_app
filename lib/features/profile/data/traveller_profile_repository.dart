import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/traveller_profile.dart';

abstract interface class TravellerProfileRepository {
  Future<TravellerProfile?> loadProfile();

  Future<void> saveProfile(TravellerProfile profile);

  Future<void> clearProfile();
}

abstract interface class TravellerProfileStore {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> remove(String key);
}

class SharedPreferencesTravellerProfileStore implements TravellerProfileStore {
  SharedPreferencesTravellerProfileStore({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const storageKey = 'ceylon_odyssey_traveller_profile';

  final SharedPreferencesAsync _preferences;

  @override
  Future<String?> read(String key) => _preferences.getString(key);

  @override
  Future<void> write(String key, String value) =>
      _preferences.setString(key, value);

  @override
  Future<void> remove(String key) => _preferences.remove(key);
}

class SharedPreferencesTravellerProfileRepository
    implements TravellerProfileRepository {
  SharedPreferencesTravellerProfileRepository({
    TravellerProfileStore? store,
    this.ownerUid,
  }) : _store = store ?? SharedPreferencesTravellerProfileStore();

  final TravellerProfileStore _store;
  final String? ownerUid;
  String get _storageKey => ownerUid == null
      ? SharedPreferencesTravellerProfileStore.storageKey
      : '${SharedPreferencesTravellerProfileStore.storageKey}:${ownerUid!}';

  @override
  Future<TravellerProfile?> loadProfile() async {
    final json = await _store.read(_storageKey);
    if (json == null || json.isEmpty) return null;
    final decoded = jsonDecode(json);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Saved traveller profile is invalid.');
    }
    return TravellerProfile.fromJson(decoded);
  }

  @override
  Future<void> saveProfile(TravellerProfile profile) =>
      _store.write(_storageKey, jsonEncode(profile.toJson()));

  @override
  Future<void> clearProfile() => _store.remove(_storageKey);
}
