import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/personal_journey.dart';

abstract interface class PersonalJourneyRepository {
  Future<List<PersonalJourney>> loadJourneys();

  Future<List<PersonalJourney>> saveJourney(PersonalJourney journey);

  Future<List<PersonalJourney>> deleteJourney(String journeyId);

  Future<List<PersonalJourney>> addEntry(
    String journeyId,
    int dayNumber,
    JourneyEntry entry,
  );

  Future<List<PersonalJourney>> updateEntry(
    String journeyId,
    int dayNumber,
    JourneyEntry entry,
  );

  Future<List<PersonalJourney>> deleteEntry(
    String journeyId,
    int dayNumber,
    String entryId,
  );

  Future<List<PersonalJourney>> reorderEntries(
    String journeyId,
    int dayNumber,
    int oldIndex,
    int newIndex,
  );

  Future<List<PersonalJourney>> setAccommodation(
    String journeyId,
    int dayNumber,
    JourneyAccommodation? accommodation,
  );

  Future<List<PersonalJourney>> restoreBackup();
}

abstract interface class PersonalJourneyStore {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> remove(String key);
}

class SharedPreferencesPersonalJourneyStore implements PersonalJourneyStore {
  SharedPreferencesPersonalJourneyStore({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const storageKey = 'ceylon_odyssey_personal_journeys';
  static const backupStorageKey = '$storageKey.backup';

  final SharedPreferencesAsync _preferences;

  @override
  Future<String?> read(String key) => _preferences.getString(key);

  @override
  Future<void> write(String key, String value) =>
      _preferences.setString(key, value);

  @override
  Future<void> remove(String key) => _preferences.remove(key);
}

class SharedPreferencesPersonalJourneyRepository
    implements PersonalJourneyRepository {
  SharedPreferencesPersonalJourneyRepository({PersonalJourneyStore? store})
    : _store = store ?? SharedPreferencesPersonalJourneyStore();

  static const schemaVersion = 1;

  final PersonalJourneyStore _store;

  @override
  Future<List<PersonalJourney>> loadJourneys() async {
    String? primary;
    Object? primaryReadError;
    try {
      primary = await _store.read(
        SharedPreferencesPersonalJourneyStore.storageKey,
      );
    } catch (error) {
      primaryReadError = error;
    }

    Object? primaryDataError;
    if (primaryReadError == null && primary != null) {
      try {
        return _decodeJourneys(primary);
      } catch (error) {
        primaryDataError = error;
      }
    }

    String? backup;
    Object? backupReadError;
    try {
      backup = await _store.read(
        SharedPreferencesPersonalJourneyStore.backupStorageKey,
      );
    } catch (error) {
      backupReadError = error;
    }

    if (backup != null) {
      try {
        final journeys = _decodeJourneys(backup);
        throw JourneyRecoveryAvailableException(
          recoveryJourneys: journeys,
          message: primaryReadError != null
              ? 'The latest local journey data could not be read. A previous saved copy is available to restore.'
              : primary == null
              ? 'The latest local journey data is missing. A previous saved copy is available to restore.'
              : 'The latest local journey data is unreadable. A previous saved copy is available to restore.',
        );
      } on JourneyRecoveryAvailableException {
        rethrow;
      } catch (error) {
        backupReadError = error;
      }
    }

    if (primaryReadError == null &&
        primary == null &&
        backup == null &&
        backupReadError == null) {
      return const [];
    }

    throw JourneyStorageException(
      'Saved journeys could not be recovered. The stored values were left untouched. '
      'Primary: ${primaryReadError ?? primaryDataError ?? 'no data'}; '
      'backup: ${backupReadError ?? (backup == null ? 'no data' : 'invalid data')}.',
    );
  }

  @override
  Future<List<PersonalJourney>> saveJourney(PersonalJourney journey) async {
    journey.validate();
    final current = await loadJourneys();
    final index = current.indexWhere((item) => item.id == journey.id);
    final updated = List<PersonalJourney>.of(current);
    if (index == -1) {
      updated.add(journey);
    } else {
      updated[index] = journey;
    }
    await _writeCollection(updated);
    return List.unmodifiable(updated);
  }

  @override
  Future<List<PersonalJourney>> deleteJourney(String journeyId) async {
    final current = await loadJourneys();
    final updated = current.where((item) => item.id != journeyId).toList();
    if (updated.length == current.length) {
      throw JourneyStorageException('Journey "$journeyId" was not found.');
    }
    await _writeCollection(updated);
    return List.unmodifiable(updated);
  }

  @override
  Future<List<PersonalJourney>> addEntry(
    String journeyId,
    int dayNumber,
    JourneyEntry entry,
  ) => _updateJourney(journeyId, (journey) {
    entry.validate();
    final day = _dayAt(journey, dayNumber);
    final updatedDay = day.copyWith(entries: [...day.entries, entry]);
    return journey.copyWith(days: _replaceDay(journey.days, updatedDay));
  });

  @override
  Future<List<PersonalJourney>> updateEntry(
    String journeyId,
    int dayNumber,
    JourneyEntry entry,
  ) => _updateJourney(journeyId, (journey) {
    entry.validate();
    final day = _dayAt(journey, dayNumber);
    final index = day.entries.indexWhere((item) => item.id == entry.id);
    if (index == -1) {
      throw JourneyStorageException('Itinerary entry not found.');
    }
    final entries = List<JourneyEntry>.of(day.entries)..[index] = entry;
    return journey.copyWith(
      days: _replaceDay(journey.days, day.copyWith(entries: entries)),
    );
  });

  @override
  Future<List<PersonalJourney>> deleteEntry(
    String journeyId,
    int dayNumber,
    String entryId,
  ) => _updateJourney(journeyId, (journey) {
    final day = _dayAt(journey, dayNumber);
    final entries = day.entries.where((item) => item.id != entryId).toList();
    if (entries.length == day.entries.length) {
      throw JourneyStorageException('Itinerary entry not found.');
    }
    return journey.copyWith(
      days: _replaceDay(journey.days, day.copyWith(entries: entries)),
    );
  });

  @override
  Future<List<PersonalJourney>> reorderEntries(
    String journeyId,
    int dayNumber,
    int oldIndex,
    int newIndex,
  ) => _updateJourney(journeyId, (journey) {
    final day = _dayAt(journey, dayNumber);
    if (oldIndex < 0 || oldIndex >= day.entries.length) {
      throw RangeError.index(oldIndex, day.entries, 'oldIndex');
    }
    if (newIndex < 0 || newIndex >= day.entries.length) {
      throw RangeError.range(newIndex, 0, day.entries.length, 'newIndex');
    }
    final entries = List<JourneyEntry>.of(day.entries);
    final entry = entries.removeAt(oldIndex);
    entries.insert(newIndex, entry);
    return journey.copyWith(
      days: _replaceDay(journey.days, day.copyWith(entries: entries)),
    );
  });

  @override
  Future<List<PersonalJourney>> setAccommodation(
    String journeyId,
    int dayNumber,
    JourneyAccommodation? accommodation,
  ) => _updateJourney(journeyId, (journey) {
    accommodation?.validate();
    final day = _dayAt(journey, dayNumber);
    return journey.copyWith(
      days: _replaceDay(
        journey.days,
        day.copyWith(
          accommodation: accommodation,
          clearAccommodation: accommodation == null,
        ),
      ),
    );
  });

  Future<List<PersonalJourney>> _updateJourney(
    String journeyId,
    PersonalJourney Function(PersonalJourney journey) update,
  ) async {
    final current = await loadJourneys();
    final index = current.indexWhere((item) => item.id == journeyId);
    if (index == -1) throw JourneyStorageException('Journey was not found.');
    final updated = List<PersonalJourney>.of(current);
    final journey = update(current[index])
        .copyWith(updatedAt: DateTime.now().toUtc());
    journey.validate();
    updated[index] = journey;
    await _writeCollection(updated);
    return List.unmodifiable(updated);
  }

  Future<void> _writeCollection(List<PersonalJourney> next) async {
    _validateCollection(next);
    final key = SharedPreferencesPersonalJourneyStore.storageKey;
    final previousRaw = await _store.read(key);
    if (previousRaw != null) {
      // Keep a validated previous copy before replacing the primary value.
      _decodeJourneys(previousRaw);
      await _store.write(
        SharedPreferencesPersonalJourneyStore.backupStorageKey,
        previousRaw,
      );
    }
    await _store.write(key, _encodeJourneys(next));
  }

  @override
  Future<List<PersonalJourney>> restoreBackup() async {
    final backupKey = SharedPreferencesPersonalJourneyStore.backupStorageKey;
    final backup = await _store.read(backupKey);
    if (backup == null) {
      throw const JourneyStorageException(
        'No previous journey copy is available.',
      );
    }
    final journeys = _decodeJourneys(backup);
    await _store.write(
      SharedPreferencesPersonalJourneyStore.storageKey,
      backup,
    );
    await _store.remove(backupKey);
    return journeys;
  }

  String _encodeJourneys(List<PersonalJourney> journeys) => jsonEncode({
    'schemaVersion': schemaVersion,
    'journeys': journeys.map((journey) => journey.toJson()).toList(),
  });

  List<PersonalJourney> _decodeJourneys(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Journey storage root must be an object.');
      }
      if (decoded['schemaVersion'] != schemaVersion) {
        throw FormatException(
          'Unsupported journey data version: ${decoded['schemaVersion']}.',
        );
      }
      final rawJourneys = decoded['journeys'];
      if (rawJourneys is! List) {
        throw const FormatException('Saved journeys must be a list.');
      }
      final journeys = rawJourneys
          .map(
            (rawJourney) =>
                PersonalJourney.fromJson(_object(rawJourney, 'journey')),
          )
          .toList(growable: false);
      _validateCollection(journeys);
      return List.unmodifiable(journeys);
    } on JourneyValidationException catch (error) {
      throw FormatException(error.message);
    } on JourneyStorageException {
      rethrow;
    } on FormatException {
      rethrow;
    } catch (error) {
      throw FormatException('Saved journey data is invalid: $error');
    }
  }

  void _validateCollection(List<PersonalJourney> journeys) {
    final ids = <String>{};
    for (final journey in journeys) {
      journey.validate();
      if (!ids.add(journey.id)) {
        throw JourneyValidationException(
          'Duplicate journey ID: ${journey.id}.',
        );
      }
    }
  }
}

JourneyDay _dayAt(PersonalJourney journey, int dayNumber) {
  if (dayNumber < 1 || dayNumber > journey.days.length) {
    throw RangeError.range(dayNumber, 1, journey.days.length, 'dayNumber');
  }
  return journey.days[dayNumber - 1];
}

List<JourneyDay> _replaceDay(List<JourneyDay> days, JourneyDay updated) =>
    List<JourneyDay>.unmodifiable([
      for (final day in days)
        day.dayNumber == updated.dayNumber ? updated : day,
    ]);

Map<String, Object?> _object(Object? value, String label) {
  if (value is Map<String, dynamic>) return Map<String, Object?>.from(value);
  throw FormatException('Saved $label must be an object.');
}
